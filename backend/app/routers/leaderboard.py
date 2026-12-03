from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..auth import current_user
from ..database import get_db
from ..models import Category, Fighter, Report, User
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
def leaderboard(user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Duolingo-style leagues: one league per rank title.

    Leagues you reached (yours and the ones below) show who is in them.
    Leagues above yours are locked: you only see how many players are there.
    """
    head_styles = dict(db.execute(
        select(Fighter.user_id, Fighter.head_style).where(Fighter.is_active, Fighter.status == "ready")
    ).all())
    players = db.scalars(select(User).order_by(User.rank_points.desc())).all()
    my_title = rank_title(user.rank_points)
    my_index = next(i for i, (_, t) in enumerate(RANKS) if t == my_title)

    tiers = []
    for i, (minimum, title) in enumerate(RANKS):
        maximum = RANKS[i + 1][0] - 1 if i + 1 < len(RANKS) else None
        in_tier = [p for p in players if rank_title(p.rank_points) == title]
        unlocked = i <= my_index
        rows = []
        if unlocked:
            for pos, p in enumerate(in_tier, start=1):
                rows.append({
                    "position": pos,
                    "user_id": p.id,
                    "nickname": p.nickname,
                    "is_bot": p.is_bot,
                    "points": p.rank_points,
                    "head_style": head_styles.get(p.id, "classic"),
                    "is_me": p.id == user.id,
                })
        tiers.append({
            "index": i,
            "title": title,
            "min_points": minimum,
            "max_points": maximum,
            "unlocked": unlocked,
            "is_current": i == my_index,
            "player_count": len(in_tier),
            "players": rows,
        })

    return {"my_points": user.rank_points, "current_tier": my_index, "tiers": tiers}


@router.post("/reports")
def report(body: ReportIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    fighter = db.get(Fighter, body.fighter_id)
    if fighter is None:
        raise HTTPException(404, "Fighter not found.")
    db.add(Report(fighter_id=fighter.id, reporter_id=user.id, reason=body.reason))
    fighter.hidden = True  # hidden until someone checks it
    db.commit()
    return {"ok": True, "message": "Thanks! This photo is hidden until we check it."}
