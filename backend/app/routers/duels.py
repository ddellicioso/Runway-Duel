from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..auth import current_user
from ..config import DEMO_MODE, VOTES_TO_CLOSE
from ..database import get_db
from ..models import Duel, Fighter, User
from ..serializers import duel_json, judge_card_json, user_json
from ..services.duels import GameError, cast_vote, close_duel, duels_to_judge, find_duel

router = APIRouter(prefix="/duels", tags=["duels"])


class VoteIn(BaseModel):
    pick: str = Field(pattern="^[ab]$")
    seconds_to_vote: float | None = None


def _get_duel(db: Session, duel_id: int) -> Duel:
    duel = db.get(Duel, duel_id)
    if duel is None:
        raise HTTPException(404, "Duel not found.")
    return duel


@router.post("/find")
def find(user: User = Depends(current_user), db: Session = Depends(get_db)):
    try:
        duel = find_duel(db, user)
    except GameError as exc:
        raise HTTPException(400, str(exc))
    return duel_json(duel, viewer=user)


@router.get("/mine")
def my_duels(user: User = Depends(current_user), db: Session = Depends(get_db)):
    mine = select(Fighter.id).where(Fighter.user_id == user.id)
    duels = db.scalars(
        select(Duel)
        .where(or_(Duel.fighter_a_id.in_(mine), Duel.fighter_b_id.in_(mine)))
        .order_by(Duel.status.desc(), Duel.id.desc())  # open first, newest first
        .limit(20)
    ).all()
    return [duel_json(d, viewer=user) for d in duels]


@router.get("/to-judge")
def to_judge(limit: int = 10, user: User = Depends(current_user), db: Session = Depends(get_db)):
    return [judge_card_json(d) for d in duels_to_judge(db, user, min(max(limit, 1), 30))]


@router.get("/{duel_id}")
def get_duel(duel_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    duel = _get_duel(db, duel_id)
    data = duel_json(duel, viewer=user)
    if duel.status == "open" and data["my_side"] is None:
        # Judges don't see names while the duel is running
        return judge_card_json(duel)
    return data


@router.post("/{duel_id}/vote")
def vote(duel_id: int, body: VoteIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    duel = _get_duel(db, duel_id)
    try:
        cast_vote(db, user, duel, body.pick, body.seconds_to_vote)
    except GameError as exc:
        raise HTTPException(400, str(exc))
    db.refresh(duel)
    total = duel.votes_a + duel.votes_b
    pct_a = round(100 * duel.votes_a / total) if total else 50
    pct_b = 100 - pct_a
    return {
        "duel_id": duel.id,
        "my_pick": body.pick,
        "percent_a": pct_a,
        "percent_b": pct_b,
        "agree_percent": pct_a if body.pick == "a" else pct_b,
        "total_votes": total,
        "votes_needed": VOTES_TO_CLOSE,
        "duel_status": duel.status,
        "me": user_json(user),
    }


@router.post("/{duel_id}/close")
def close_now(duel_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Demo mode only: end a duel right now during a presentation."""
    if not DEMO_MODE:
        raise HTTPException(403, "Only available in demo mode.")
    duel = _get_duel(db, duel_id)
    close_duel(db, duel)
    return duel_json(duel, viewer=user)
