"""App settings, read from environment variables.

Set them in a `.env` file or in your shell, for example:
    DEMO_MODE=1 uvicorn app.main:app --reload
"""
import os
from pathlib import Path


def _bool(name: str, default: bool = False) -> bool:
    return os.getenv(name, "1" if default else "0").lower() in ("1", "true", "yes", "on")


BASE_DIR = Path(__file__).resolve().parent.parent

# SQLite works out of the box. Use PostgreSQL in production / docker-compose:
# postgresql+psycopg2://runway:runway@db:5432/runway
DATABASE_URL = os.getenv("DATABASE_URL", f"sqlite:///{BASE_DIR / 'runway_duel.db'}")

# Where uploaded photos and finished avatars are stored.
MEDIA_DIR = Path(os.getenv("MEDIA_DIR", BASE_DIR / "media"))
MEDIA_URL = "/media"

# Market demo mode: duels close fast so visitors see the result at the stand.
DEMO_MODE = _bool("DEMO_MODE")
VOTES_TO_CLOSE = int(os.getenv("VOTES_TO_CLOSE", "5" if DEMO_MODE else "20"))
DUEL_MINUTES = int(os.getenv("DUEL_MINUTES", "2" if DEMO_MODE else "60"))
CLOSER_INTERVAL_SECONDS = int(os.getenv("CLOSER_INTERVAL_SECONDS", "10" if DEMO_MODE else "60"))

# Bot judges vote on duels nobody is voting on (clearly marked as bots).
BOT_JUDGES = _bool("BOT_JUDGES", default=DEMO_MODE)

# Ranking
# Points a new player starts with. 1000 = Laundry Pile, 1550 = Mannequin (handy for demos)
START_RATING = int(os.getenv("START_POINTS", "1000"))
ELO_K = 32
JUDGE_POINTS_PER_VOTE = 5
JUDGE_WINNER_BONUS = 10

# Avatar style guide (keep in sync with your head drawings!)
AVATAR_HEIGHT = 1024          # every body image is resized to this height
LINE_PX = 6                   # outline thickness on a 1024 px tall avatar
LINE_COLOR_HEX = "#2B2220"    # Ink
# Cartoon filter strength. More cartoon = fewer colours, more smoothing, bigger blobs.
COLOR_COUNT = 9               # starting colours, similar ones get merged below (6-12)
MERGE_DISTANCE = 16           # merge light/shadow versions of one colour (higher = flatter, 10-25)
MIN_REGION_SHARE = 0.002      # patches smaller than this share of the body get absorbed
SMOOTH_PASSES = 4             # how much fabric texture/noise is smoothed away (2-6)
BLOB_CLEANUP = 7              # removes small colour specks, must be odd (5-15)
SATURATION_BOOST = 1.35       # 1.0 = real colours, higher = cuter/brighter
MIN_LINE_AREA = 60            # line bits smaller than this (pixels) are removed
EDGE_CONTRAST = 24            # only draw a line between really different colours (15-40)
OUTLINE_SMOOTHING = 4         # how smooth/round the body outline is (0-8)

MEDIA_DIR.mkdir(parents=True, exist_ok=True)
(MEDIA_DIR / "uploads").mkdir(exist_ok=True)
(MEDIA_DIR / "avatars").mkdir(exist_ok=True)
