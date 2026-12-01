"""Turn database rows into the JSON the app receives."""
from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.orm import Session

from .config import MEDIA_URL, VOTES_TO_CLOSE
from .models import Duel, Fighter, Rivalry, User, now
from .services.ranks import judge_title, next_rank, rank_title


def media_url(path: str | None) -> str | None:
    return f"{MEDIA_URL}/{path}" if path else None


def user_json(user: User) -> dict:
    nxt, needed = next_rank(user.rank_points)
    return {
        "id": user.id,
        "nickname": user.nickname,
        "is_bot": user.is_bot,
        "rank_points": user.rank_points,
        "rank_title": rank_title(user.rank_points),
        "next_rank": nxt,
        "points_to_next_rank": needed,
        "judge_points": user.judge_points,
        "judge_streak": user.judge_streak,
        "judge_title": judge_title(user.judge_points),
    }


def fighter_json(f: Fighter, anonymous: bool = False) -> dict:
    data = {
        "id": f.id,
        "status": f.status,
        "error": f.error,
        "body_url": media_url(f.body_path),
        "head_style": f.head_style,
        "neck_x": f.neck_x,
        "neck_y": f.neck_y,
    }
    if not anonymous:
        data.update({
            "name": f.name,
            "user_id": f.user_id,
            "rank_points": f.user.rank_points,
            "rank_title": rank_title(f.user.rank_points),
        })
    return data


def category_json(duel: Duel) -> dict:
    c = duel.category
    return {"id": c.id, "question": c.question, "short_name": c.short_name, "hint": c.hint}


def seconds_left(duel: Duel) -> int:
    return max(0, int((duel.ends_at - now()).total_seconds())) if duel.status == "open" else 0


def duel_json(duel: Duel, viewer: User | None = None) -> dict:
    """Full duel. For the viewer's own duel, `me`/`opponent` say which side is theirs."""
    closed = duel.status == "closed"
    data = {
        "id": duel.id,
        "status": duel.status,
        "category": category_json(duel),
        "a": fighter_json(duel.fighter_a),
        "b": fighter_json(duel.fighter_b),
        "votes_a": duel.votes_a,
        "votes_b": duel.votes_b,
        "votes_needed": VOTES_TO_CLOSE,
        "seconds_left": seconds_left(duel),
        "winner": None,
        "points_change_a": duel.points_change_a if closed else 0,
        "points_change_b": duel.points_change_b if closed else 0,
    }
    if closed:
        if duel.winner_fighter_id is None:
            data["winner"] = "draw"
        else:
            data["winner"] = "a" if duel.winner_fighter_id == duel.fighter_a_id else "b"
    if viewer is not None:
        if duel.fighter_a.user_id == viewer.id:
            data["my_side"] = "a"
        elif duel.fighter_b.user_id == viewer.id:
            data["my_side"] = "b"
        else:
            data["my_side"] = None
    return data


def judge_card_json(duel: Duel) -> dict:
    """A duel for judging: names hidden until it ends."""
    return {
        "id": duel.id,
        "category": category_json(duel),
        "a": fighter_json(duel.fighter_a, anonymous=True),
        "b": fighter_json(duel.fighter_b, anonymous=True),
        "total_votes": duel.votes_a + duel.votes_b,
        "votes_needed": VOTES_TO_CLOSE,
    }


def nemeses_json(db: Session, user: User) -> list[dict]:
    rows = db.scalars(select(Rivalry).where(Rivalry.user_id == user.id, Rivalry.is_nemesis)).all()
    return [{"user_id": r.rival_id, "nickname": db.get(User, r.rival_id).nickname, "losses": r.losses}
            for r in rows]
