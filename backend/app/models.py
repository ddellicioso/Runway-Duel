"""Database tables."""
import uuid
from datetime import datetime, timezone

from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .config import START_RATING
from .database import Base


def now() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


def new_token() -> str:
    return uuid.uuid4().hex


class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(primary_key=True)
    nickname: Mapped[str] = mapped_column(String(40))
    token: Mapped[str] = mapped_column(String(64), unique=True, index=True, default=new_token)
    is_bot: Mapped[bool] = mapped_column(Boolean, default=False)
    rank_points: Mapped[int] = mapped_column(Integer, default=START_RATING)
    judge_points: Mapped[int] = mapped_column(Integer, default=0)
    judge_streak: Mapped[int] = mapped_column(Integer, default=0)
    last_vote_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=now)

    fighters: Mapped[list["Fighter"]] = relationship(back_populates="user")


class Fighter(Base):
    """An avatar made from one outfit photo.

    The server stores the BODY layer (cartoon-filtered outfit, real face removed).
    The HEAD is a drawn layer picked in the app (`head_style`) and placed at the
    neck point, so the app can swap heads and animate them without new images.
    """
    __tablename__ = "fighters"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    name: Mapped[str] = mapped_column(String(40), default="New fighter")
    status: Mapped[str] = mapped_column(String(16), default="processing")  # processing | ready | failed
    error: Mapped[str | None] = mapped_column(String(200), nullable=True)
    body_path: Mapped[str | None] = mapped_column(String(300), nullable=True)
    head_style: Mapped[str] = mapped_column(String(30), default="classic")
    neck_x: Mapped[float] = mapped_column(Float, default=0.5)   # 0..1 of image width
    neck_y: Mapped[float] = mapped_column(Float, default=0.28)  # 0..1 of image height
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    hidden: Mapped[bool] = mapped_column(Boolean, default=False)  # hidden after a report
    created_at: Mapped[datetime] = mapped_column(DateTime, default=now)

    user: Mapped[User] = relationship(back_populates="fighters")


class Category(Base):
    """A duel question, e.g. 'Who would survive a zombie apocalypse?'"""
    __tablename__ = "categories"

    id: Mapped[int] = mapped_column(primary_key=True)
    question: Mapped[str] = mapped_column(String(120))
    short_name: Mapped[str] = mapped_column(String(40))
    hint: Mapped[str] = mapped_column(String(160))


class Duel(Base):
    __tablename__ = "duels"

    id: Mapped[int] = mapped_column(primary_key=True)
    fighter_a_id: Mapped[int] = mapped_column(ForeignKey("fighters.id"))
    fighter_b_id: Mapped[int] = mapped_column(ForeignKey("fighters.id"))
    category_id: Mapped[int] = mapped_column(ForeignKey("categories.id"))
    status: Mapped[str] = mapped_column(String(10), default="open")  # open | closed
    winner_fighter_id: Mapped[int | None] = mapped_column(ForeignKey("fighters.id"), nullable=True)
    votes_a: Mapped[int] = mapped_column(Integer, default=0)
    votes_b: Mapped[int] = mapped_column(Integer, default=0)
    points_change_a: Mapped[int] = mapped_column(Integer, default=0)
    points_change_b: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=now)
    ends_at: Mapped[datetime] = mapped_column(DateTime)
    closed_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    fighter_a: Mapped[Fighter] = relationship(foreign_keys=[fighter_a_id])
    fighter_b: Mapped[Fighter] = relationship(foreign_keys=[fighter_b_id])
    winner: Mapped[Fighter | None] = relationship(foreign_keys=[winner_fighter_id])
    category: Mapped[Category] = relationship()


class Vote(Base):
    __tablename__ = "votes"
    __table_args__ = (UniqueConstraint("duel_id", "voter_id", name="one_vote_per_duel"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    duel_id: Mapped[int] = mapped_column(ForeignKey("duels.id"), index=True)
    voter_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    pick: Mapped[str] = mapped_column(String(1))  # "a" | "b"
    is_bot: Mapped[bool] = mapped_column(Boolean, default=False)
    counted: Mapped[bool] = mapped_column(Boolean, default=True)  # False = ignored as suspicious
    seconds_to_vote: Mapped[float | None] = mapped_column(Float, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=now)


class Rivalry(Base):
    """Lose to the same user twice and they become your Nemesis."""
    __tablename__ = "rivalries"
    __table_args__ = (UniqueConstraint("user_id", "rival_id", name="one_rivalry"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    rival_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    losses: Mapped[int] = mapped_column(Integer, default=0)
    is_nemesis: Mapped[bool] = mapped_column(Boolean, default=False)


class Report(Base):
    __tablename__ = "reports"

    id: Mapped[int] = mapped_column(primary_key=True)
    fighter_id: Mapped[int] = mapped_column(ForeignKey("fighters.id"))
    reporter_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    reason: Mapped[str] = mapped_column(String(200), default="")
    status: Mapped[str] = mapped_column(String(12), default="open")  # open | checked
    created_at: Mapped[datetime] = mapped_column(DateTime, default=now)
