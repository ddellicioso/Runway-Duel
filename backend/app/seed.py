"""Starter content so the app is never empty: duel questions, starter fighters
(clearly marked as bots) with simple drawn outfits, and a few open duels to judge.
Runs automatically on startup when the database is empty."""
from __future__ import annotations

import random
from datetime import timedelta

from PIL import Image, ImageDraw
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .config import AVATAR_HEIGHT, DUEL_MINUTES, LINE_COLOR_HEX, LINE_PX, MEDIA_DIR
from .models import Category, Duel, Fighter, User, now

CATEGORIES = [
    ("Who would survive a zombie apocalypse?", "Zombie-proof",
     "Think: comfy shoes, layers, could you run in it?"),
    ("Who looks most like they crashed a wedding?", "Wedding crasher",
     "Too fancy, too much, trying too hard."),
    ("Who probably owns 14 cats?", "14 cats",
     "Cosy, a bit chaotic, maybe some fur on it."),
    ("Who is the final boss of the grocery store?", "Grocery boss",
     "Confident, practical, ready for the self-checkout."),
    ("Who would win a dance battle at 3 a.m.?", "3 a.m. dancer",
     "Shiny, bold, easy to move in."),
    ("Who is secretly a time traveller?", "Time traveller",
     "Pieces from different decades in one outfit."),
    ("Who would a pigeon trust?", "Pigeon approved",
     "Calm colours, park-bench energy."),
    ("Who is dressed for a job interview at a castle?", "Castle interview",
     "Fancy but in a slightly medieval way."),
    ("Whose outfit would make grandma proud?", "Grandma approved",
     "Neat, warm, would survive a family dinner."),
    ("Who looks like the main character today?", "Main character",
     "The outfit everyone looks at first."),
]

# Starter fighters, spread over every rank so each league has people in it.
# (name, points)
BOTS = [
    ("Sock Oracle", 1080), ("Beige Tornado", 1040), ("Pajama Diplomat", 990), ("Mismatched Socks", 960),
    ("Tote Bag Goblin", 1460), ("Crocs Enjoyer", 1390), ("Plaid Wizard", 1320), ("Cardigan Cult", 1250),
    ("Beanie Baron", 1180),
    ("Velvet Menace", 1760), ("Pigeon Queen", 1700), ("Noodle Noodle", 1640), ("Corduroy Queen", 1580),
    ("Gremlin in Gingham", 1520),
    ("Doodle Menace", 2120), ("Puffer Prince", 1990), ("Tiny Trench Coat", 1880),
    ("Grocery Store Final Boss", 2390), ("Scarf Tornado", 2280), ("Cargo Pants Wizard", 2210),
]
BOT_NAMES = [name for name, _ in BOTS]
HEAD_STYLES = ["classic", "cat_ears", "frog_hat", "sleepy", "dramatic"]

# Pastel palette from the style guide + a few clothing basics
COLORS = ["#F7A8C4", "#CDB8F0", "#A9D4F5", "#B5EAD7", "#FFB4A2", "#FFE49C",
          "#FFFFFF", "#6B8CCE", "#8FBF9F", "#C9A27E", "#3B3B4F", "#E2725B"]
SKIN = ["#F2C9A8", "#E0AC88", "#C68863", "#8D5A3B", "#5C3A24"]


def _draw_starter_outfit(path, seed: int) -> None:
    """Simple cartoon outfit in the same style as the filter (flat + Ink lines)."""
    rnd = random.Random(seed)
    h = int(AVATAR_HEIGHT * 0.78)
    w = int(h * 0.5)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ink, lw = LINE_COLOR_HEX, LINE_PX
    top, bottom, shoe = rnd.sample(COLORS, 2) + [rnd.choice(["#2B2220", "#FFFFFF", "#E2725B"])]
    skin = rnd.choice(SKIN)
    cx = w // 2

    # neck + arms
    d.rectangle([cx - 22, 0, cx + 22, 40], fill=skin, outline=ink, width=lw)
    d.rounded_rectangle([cx - 150, 40, cx - 100, 330], 24, fill=top, outline=ink, width=lw)
    d.rounded_rectangle([cx + 100, 40, cx + 150, 330], 24, fill=top, outline=ink, width=lw)
    d.ellipse([cx - 150, 320, cx - 100, 370], fill=skin, outline=ink, width=lw)
    d.ellipse([cx + 100, 320, cx + 150, 370], fill=skin, outline=ink, width=lw)

    # bottom: skirt or trousers
    if rnd.random() < 0.5:
        d.rectangle([cx - 30 - 20, 330, cx - 10, 720], fill=skin, outline=ink, width=lw)
        d.rectangle([cx + 10, 330, cx + 50, 720], fill=skin, outline=ink, width=lw)
        d.polygon([(cx - 100, 300), (cx + 100, 300), (cx + 140, 520), (cx - 140, 520)],
                  fill=bottom, outline=ink, width=lw)
        for x in range(-80, 100, 40):  # pleats
            d.line([(cx + x, 305), (cx + int(x * 1.35), 515)], fill=ink, width=max(2, lw // 2))
    else:
        d.rectangle([cx - 95, 300, cx - 5, 720], fill=bottom, outline=ink, width=lw)
        d.rectangle([cx + 5, 300, cx + 95, 720], fill=bottom, outline=ink, width=lw)

    # top with a pattern
    d.rounded_rectangle([cx - 105, 30, cx + 105, 320], 30, fill=top, outline=ink, width=lw)
    pattern = rnd.choice(["stripes", "dots", "plain", "heart"])
    accent = rnd.choice([c for c in COLORS if c != top])
    if pattern == "stripes":
        for y in range(70, 300, 44):
            d.line([(cx - 100, y), (cx + 100, y)], fill=accent, width=14)
    elif pattern == "dots":
        for y in range(70, 300, 50):
            for x in range(-75, 90, 50):
                d.ellipse([cx + x - 9, y - 9, cx + x + 9, y + 9], fill=accent)
    elif pattern == "heart":
        d.ellipse([cx - 40, 120, cx, 160], fill=accent)
        d.ellipse([cx, 120, cx + 40, 160], fill=accent)
        d.polygon([(cx - 40, 145), (cx + 40, 145), (cx, 200)], fill=accent)
    d.rounded_rectangle([cx - 105, 30, cx + 105, 320], 30, outline=ink, width=lw)

    # shoes
    d.rounded_rectangle([cx - 80, 700, cx - 5, 760], 18, fill=shoe, outline=ink, width=lw)
    d.rounded_rectangle([cx + 5, 700, cx + 80, 760], 18, fill=shoe, outline=ink, width=lw)
    img.save(path)


def seed(db: Session) -> None:
    if db.scalar(select(func.count(Category.id))) == 0:
        db.add_all(Category(question=q, short_name=s, hint=h) for q, s, h in CATEGORIES)
        db.commit()

    # Add any starter fighter that doesn't exist yet (safe to run on an old database)
    existing = set(db.scalars(select(User.nickname).where(User.is_bot)).all())
    for i, (name, points) in enumerate(BOTS):
        if name in existing:
            continue
        bot = User(nickname=name, is_bot=True, rank_points=points)
        db.add(bot)
        db.flush()
        slug = "".join(ch if ch.isalnum() else "_" for ch in name.lower())
        rel = f"avatars/starter_{slug}.png"
        _draw_starter_outfit(MEDIA_DIR / rel, seed=i)
        db.add(Fighter(user_id=bot.id, name=name, status="ready", body_path=rel,
                       head_style=HEAD_STYLES[i % len(HEAD_STYLES)], neck_x=0.5, neck_y=0.0))
    db.commit()

    # A few open duels so the Judge screen has cards right away
    if db.scalar(select(func.count(Duel.id)).where(Duel.status == "open")) == 0:
        fighters = db.scalars(
            select(Fighter).join(User, Fighter.user_id == User.id).where(User.is_bot, Fighter.is_active)
        ).all()
        cats = db.scalars(select(Category)).all()
        rnd = random.Random()
        for _ in range(8):
            a, b = rnd.sample(fighters, 2)
            db.add(Duel(fighter_a_id=a.id, fighter_b_id=b.id, category_id=rnd.choice(cats).id,
                        ends_at=now() + timedelta(minutes=DUEL_MINUTES)))
        db.commit()
