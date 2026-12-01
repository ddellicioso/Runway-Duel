"""Game logic: matchmaking, voting rules, closing duels, bot judges."""
from __future__ import annotations

import random
from datetime import timedelta

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from ..config import (
    BOT_JUDGES,
    DUEL_MINUTES,
    JUDGE_POINTS_PER_VOTE,
    JUDGE_WINNER_BONUS,
    VOTES_TO_CLOSE,
)
from ..models import Category, Duel, Fighter, Rivalry, User, Vote, now
from .ranks import elo_change

MAX_OPEN_DUELS_PER_USER = 3
MIN_SECONDS_TO_VOTE = 0.6      # faster than this = not really looking
STREAK_RESET_MINUTES = 30


class GameError(ValueError):
    """A rule was broken; the message is shown to the user."""


# ---------------------------------------------------------------- matchmaking

def active_fighter(db: Session, user: User) -> Fighter | None:
    return db.scalar(
        select(Fighter)
        .where(Fighter.user_id == user.id, Fighter.is_active, Fighter.status == "ready")
        .order_by(Fighter.id.desc())
    )


def find_duel(db: Session, user: User) -> Duel:
    """Pair the user's fighter with someone of a similar rating."""
    mine = active_fighter(db, user)
    if mine is None:
        raise GameError("Make your fighter first!")

    open_count = db.scalar(
        select(func.count(Duel.id)).where(
            Duel.status == "open",
            or_(Duel.fighter_a_id == mine.id, Duel.fighter_b_id == mine.id),
        )
    )
    if open_count >= MAX_OPEN_DUELS_PER_USER:
        raise GameError(f"You already have {open_count} duels on the runway. Wait for one to end!")

    # Never the same pair twice in a row
    last = db.scalar(
        select(Duel)
        .where(or_(Duel.fighter_a_id == mine.id, Duel.fighter_b_id == mine.id))
        .order_by(Duel.id.desc())
    )
    last_opponent = None
    if last is not None:
        last_opponent = last.fighter_b_id if last.fighter_a_id == mine.id else last.fighter_a_id

    candidates = db.scalars(
        select(Fighter)
        .join(User, Fighter.user_id == User.id)
        .where(
            Fighter.user_id != user.id,
            Fighter.is_active,
            Fighter.status == "ready",
            Fighter.hidden.is_(False),
        )
    ).all()
    candidates = [f for f in candidates if f.id != last_opponent] or candidates
    if not candidates:
        raise GameError("No opponents yet. Ask a friend to make a fighter!")

    # Closest ratings first, then a bit of randomness among the best 5
    candidates.sort(key=lambda f: abs(f.user.rank_points - user.rank_points))
    opponent = random.choice(candidates[:5])

    category = random.choice(db.scalars(select(Category)).all())
    a, b = (mine, opponent) if random.random() < 0.5 else (opponent, mine)
    duel = Duel(
        fighter_a_id=a.id,
        fighter_b_id=b.id,
        category_id=category.id,
        ends_at=now() + timedelta(minutes=DUEL_MINUTES),
    )
    db.add(duel)
    db.commit()
    db.refresh(duel)
    return duel


# ---------------------------------------------------------------- judging

def duels_to_judge(db: Session, user: User, limit: int = 10) -> list[Duel]:
    """Open duels this user may vote on: not their own, not voted yet."""
    my_fighters = select(Fighter.id).where(Fighter.user_id == user.id)
    voted = select(Vote.duel_id).where(Vote.voter_id == user.id)
    hidden = select(Fighter.id).where(Fighter.hidden)
    return list(
        db.scalars(
            select(Duel)
            .where(
                Duel.status == "open",
                Duel.fighter_a_id.not_in(my_fighters),
                Duel.fighter_b_id.not_in(my_fighters),
                Duel.id.not_in(voted),
                Duel.fighter_a_id.not_in(hidden),
                Duel.fighter_b_id.not_in(hidden),
            )
            .order_by((Duel.votes_a + Duel.votes_b).asc(), Duel.created_at.asc())
            .limit(limit)
        ).all()
    )


def _looks_suspicious(db: Session, user: User, pick: str, seconds: float | None) -> bool:
    if seconds is not None and seconds < MIN_SECONDS_TO_VOTE:
        return True
    last_picks = db.scalars(
        select(Vote.pick).where(Vote.voter_id == user.id).order_by(Vote.id.desc()).limit(15)
    ).all()
    # Always picking the same side 15 times in a row = not judging the outfits
    return len(last_picks) == 15 and all(p == pick for p in last_picks)


def cast_vote(db: Session, user: User, duel: Duel, pick: str, seconds: float | None) -> Vote:
    if pick not in ("a", "b"):
        raise GameError("Pick 'a' or 'b'.")
    if duel.status != "open":
        raise GameError("This duel already ended.")
    if user.id in (duel.fighter_a.user_id, duel.fighter_b.user_id):
        raise GameError("You can't vote on your own duel!")
    if db.scalar(select(Vote).where(Vote.duel_id == duel.id, Vote.voter_id == user.id)):
        raise GameError("You already voted on this duel.")

    counted = user.is_bot or not _looks_suspicious(db, user, pick, seconds)
    vote = Vote(duel_id=duel.id, voter_id=user.id, pick=pick, is_bot=user.is_bot,
                counted=counted, seconds_to_vote=seconds)
    db.add(vote)
    if counted:
        if pick == "a":
            duel.votes_a += 1
        else:
            duel.votes_b += 1

    if not user.is_bot:
        t = now()
        recent = user.last_vote_at and t - user.last_vote_at < timedelta(minutes=STREAK_RESET_MINUTES)
        user.judge_streak = user.judge_streak + 1 if recent else 1
        user.last_vote_at = t
        user.judge_points += JUDGE_POINTS_PER_VOTE

    db.commit()
    if duel.votes_a + duel.votes_b >= VOTES_TO_CLOSE:
        close_duel(db, duel)
    return vote


# ---------------------------------------------------------------- closing

def close_duel(db: Session, duel: Duel) -> None:
    if duel.status != "open":
        return
    user_a, user_b = duel.fighter_a.user, duel.fighter_b.user

    if duel.votes_a == duel.votes_b:
        score_a, winner = 0.5, None
    elif duel.votes_a > duel.votes_b:
        score_a, winner = 1.0, duel.fighter_a
    else:
        score_a, winner = 0.0, duel.fighter_b

    change_a, change_b = elo_change(user_a.rank_points, user_b.rank_points, score_a)
    user_a.rank_points = max(0, user_a.rank_points + change_a)
    user_b.rank_points = max(0, user_b.rank_points + change_b)
    duel.points_change_a, duel.points_change_b = change_a, change_b
    duel.winner_fighter_id = winner.id if winner else None
    duel.status = "closed"
    duel.closed_at = now()

    if winner is not None:
        winning_pick = "a" if winner.id == duel.fighter_a_id else "b"
        # Bonus for judges who picked the winner
        for vote in db.scalars(select(Vote).where(Vote.duel_id == duel.id, Vote.counted)).all():
            if vote.pick == winning_pick and not vote.is_bot:
                voter = db.get(User, vote.voter_id)
                voter.judge_points += JUDGE_WINNER_BONUS
        loser_user = user_b if winner.id == duel.fighter_a_id else user_a
        winner_user = user_a if loser_user is user_b else user_b
        _add_loss(db, loser_user, winner_user)

    db.commit()


def _add_loss(db: Session, loser: User, winner: User) -> None:
    rivalry = db.scalar(select(Rivalry).where(Rivalry.user_id == loser.id, Rivalry.rival_id == winner.id))
    if rivalry is None:
        rivalry = Rivalry(user_id=loser.id, rival_id=winner.id, losses=0)
        db.add(rivalry)
    rivalry.losses += 1
    if rivalry.losses >= 2:
        rivalry.is_nemesis = True


def close_due_duels(db: Session) -> int:
    """Called every minute by the background loop (the 'duel closer')."""
    due = db.scalars(
        select(Duel).where(
            Duel.status == "open",
            or_(Duel.ends_at <= now(), (Duel.votes_a + Duel.votes_b) >= VOTES_TO_CLOSE),
        )
    ).all()
    for duel in due:
        close_duel(db, duel)
    return len(due)


def bot_judges_tick(db: Session) -> None:
    """Demo helper: starter bots cast a few votes so duels don't wait forever."""
    if not BOT_JUDGES:
        return
    bots = db.scalars(select(User).where(User.is_bot)).all()
    if not bots:
        return
    for duel in db.scalars(select(Duel).where(Duel.status == "open")).all():
        if random.random() > 0.6:
            continue
        voted = set(db.scalars(select(Vote.voter_id).where(Vote.duel_id == duel.id)).all())
        free = [b for b in bots
                if b.id not in voted and b.id not in (duel.fighter_a.user_id, duel.fighter_b.user_id)]
        if free and duel.status == "open":
            try:
                cast_vote(db, random.choice(free), duel, random.choice("ab"), None)
            except GameError:
                db.rollback()
