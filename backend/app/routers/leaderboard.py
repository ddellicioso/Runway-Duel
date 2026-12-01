from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..auth import current_user
from ..database import get_db
from ..models import Category, Duel, Fighter, Report, User
from ..services.ranks import RANKS, rank_title

router = APIRouter(tags=["leaderboard"])


class ReportIn(BaseModel):
    fighter_id: int
    reason: str = Field(default="", max_length=200)


@router.get("/categories")
def categories(db: Session = Depends(get_db)):
    return [{"id": c.id, "question": c.question, "short_name": c.short_name, "hint": c.hint}
            for c in db.scalars(select(Category)).all()]


@router.get("/ranks")
def ranks():
    return [{"min_points": m, "title": t} for m, t in RANKS]


@router.get("/leaderboard")
def leaderboard(category_id: int | None = None, user: User = Depends(current_user),
                db: Session = Depends(get_db)):
    """Overall: by rank points. Per category: by number of wins in that category."""
    if category_id is None:
        users = db.scalars(select(User).order_by(User.rank_points.desc())).all()
        rows = [{"user_id": u.id, "nickname": u.nickname, "is_bot": u.is_bot,
                 "score": u.rank_points, "rank_title": rank_title(u.rank_points)} for u in users]
        score_label = "pts"
    else:
        wins = db.execute(
            select(Fighter.user_id, func.count(Duel.id).label("wins"))
            .join(Fighter, Duel.winner_fighter_id == Fighter.id)
            .where(Duel.category_id == category_id, Duel.status == "closed")
            .group_by(Fighter.user_id)
            .order_by(func.count(Duel.id).desc())
        ).all()
        rows = []
        for user_id, count in wins:
            u = db.get(User, user_id)
            rows.append({"user_id": u.id, "nickname": u.nickname, "is_bot": u.is_bot,
                         "score": count, "rank_title": rank_title(u.rank_points)})
        score_label = "wins"

    for i, row in enumerate(rows, start=1):
        row["position"] = i
    me = next((r for r in rows if r["user_id"] == user.id), None)
    return {"score_label": score_label, "top": rows[:20], "me": me}


@router.post("/reports")
def report(body: ReportIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    fighter = db.get(Fighter, body.fighter_id)
    if fighter is None:
        raise HTTPException(404, "Fighter not found.")
    db.add(Report(fighter_id=fighter.id, reporter_id=user.id, reason=body.reason))
    fighter.hidden = True  # hidden until someone checks it
    db.commit()
    return {"ok": True, "message": "Thanks! This photo is hidden until we check it."}
