"""Very simple auth for a school project: the app gets a random token when it
creates a user and sends it back in the `X-User-Token` header.
(For a real app you would add proper accounts / login.)"""
from fastapi import Depends, Header, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from .database import get_db
from .models import User


def current_user(x_user_token: str = Header(...), db: Session = Depends(get_db)) -> User:
    user = db.scalar(select(User).where(User.token == x_user_token))
    if user is None:
        raise HTTPException(status_code=401, detail="Unknown user, please restart the app.")
    return user
