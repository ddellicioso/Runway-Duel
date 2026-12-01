"""Runway Duel API.

Run locally:   uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
API docs:      http://localhost:8000/docs
"""
import asyncio
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from .config import CLOSER_INTERVAL_SECONDS, DEMO_MODE, DUEL_MINUTES, MEDIA_DIR, MEDIA_URL, VOTES_TO_CLOSE
from .database import Base, SessionLocal, engine
from .routers import duels, fighters, leaderboard, users
from .seed import seed
from .services.duels import bot_judges_tick, close_due_duels

logging.basicConfig(level=logging.INFO)
log = logging.getLogger("runway")


async def duel_closer_loop() -> None:
    """Background job: closes duels that reached enough votes or ran out of time."""
    while True:
        await asyncio.sleep(CLOSER_INTERVAL_SECONDS)
        db = SessionLocal()
        try:
            bot_judges_tick(db)
            closed = close_due_duels(db)
            if closed:
                log.info("closed %s duel(s)", closed)
        except Exception:  # keep the loop alive
            log.exception("duel closer failed")
            db.rollback()
        finally:
            db.close()


@asynccontextmanager
async def lifespan(app: FastAPI):
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        seed(db)
    log.info("Runway Duel API ready (demo mode: %s, %s votes or %s min per duel)",
             DEMO_MODE, VOTES_TO_CLOSE, DUEL_MINUTES)
    task = asyncio.create_task(duel_closer_loop())
    yield
    task.cancel()


app = FastAPI(title="Runway Duel API", version="1.0.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
app.mount(MEDIA_URL, StaticFiles(directory=MEDIA_DIR), name="media")

app.include_router(users.router)
app.include_router(fighters.router)
app.include_router(duels.router)
app.include_router(leaderboard.router)


@app.get("/health")
def health():
    return {"ok": True, "demo_mode": DEMO_MODE, "votes_to_close": VOTES_TO_CLOSE, "duel_minutes": DUEL_MINUTES}
