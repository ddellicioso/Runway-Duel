"""Prepare the database for a demo / presentation.

    python demo_setup.py            -> you become a Mannequin (1550 pts)
    python demo_setup.py 1250       -> you get 1250 pts (Thrift Bin)

It also puts the starter fighters back on their spread over all leagues,
so every league you have unlocked has people in it.
Run it while the server is stopped, or just restart the server afterwards.
"""
import sys

from sqlalchemy import select

from app.database import Base, SessionLocal, engine
from app.models import User
from app.seed import BOTS, seed
from app.services.ranks import rank_title


def main() -> None:
    points = int(sys.argv[1]) if len(sys.argv) > 1 else 1550
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        seed(db)  # adds any missing starter fighters
        bot_points = dict(BOTS)
        for bot in db.scalars(select(User).where(User.is_bot)).all():
            if bot.nickname in bot_points:
                bot.rank_points = bot_points[bot.nickname]
        players = db.scalars(select(User).where(User.is_bot.is_(False))).all()
        for player in players:
            player.rank_points = points
        db.commit()
    print(f"✓ {len(players)} player(s) set to {points} pts ({rank_title(points)})")
    print("✓ starter fighters spread over all leagues")


if __name__ == "__main__":
    main()
