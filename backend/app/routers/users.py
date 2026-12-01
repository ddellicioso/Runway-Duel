from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from ..auth import current_user
from ..database import get_db
from ..models import Duel, User
from ..serializers import fighter_json, nemeses_json, user_json
from ..services.duels import active_fighter

router = APIRouter(tags=["users"])


class NewUser(BaseModel):
    nickname: str = Field(default="New fighter", max_length=40)


class UserUpdate(BaseModel):
    nickname: str = Field(min_length=1, max_length=40)


@router.post("/users")
def create_user(body: NewUser, db: Session = Depends(get_db)):
    """Called once on first launch. Keep the returned token on the phone."""
    user = User(nickname=body.nickname.strip() or "New fighter")
    db.add(user)
    db.commit()
    db.refresh(user)
    return {"token": user.token, "user": user_json(user)}


@router.get("/me")
def me(user: User = Depends(current_user), db: Session = Depends(get_db)):
    fighter = active_fighter(db, user)
    open_duels = 0
    if fighter is not None:
        open_duels = db.scalar(
            select(func.count(Duel.id)).where(
                Duel.status == "open",
                or_(Duel.fighter_a_id == fighter.id, Duel.fighter_b_id == fighter.id),
            )
        )
    return {
        "user": user_json(user),
        "fighter": fighter_json(fighter) if fighter else None,
        "open_duels": open_duels,
        "nemeses": nemeses_json(db, user),
    }


@router.patch("/me")
def update_me(body: UserUpdate, user: User = Depends(current_user), db: Session = Depends(get_db)):
    user.nickname = body.nickname.strip()
    db.commit()
    return user_json(user)
