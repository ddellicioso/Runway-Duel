# Runway Duel 👗⚔️

**Snap your outfit. Battle strangers. The crowd decides.**

Runway Duel turns a photo of your outfit into a cute cartoon fighter. You duel
strangers' outfits in silly questions like *"Who would survive a zombie apocalypse?"*,
and other players swipe to vote. Your real face is never shown or stored.

- **App:** Flutter (Android + iOS)
- **Server:** Python FastAPI + SQLite/PostgreSQL + OpenCV image pipeline

```
runway-duel/
├── app/                      Flutter app
│   ├── lib/
│   │   ├── main.dart / app.dart
│   │   ├── config.dart       server address, demo switches
│   │   ├── theme/            pastel palette + Material motion transitions
│   │   ├── data/             API client + data models
│   │   ├── state/session.dart
│   │   ├── widgets/          avatar (body + head layers), vote bar, bird, …
│   │   └── screens/          welcome → camera → processing → fighter → ready → tabs
│   ├── assets/heads/         ← your head drawings go here
│   ├── assets/faces/         ← your face/expression drawings go here
│   └── tool/setup_platforms.py
├── backend/                  FastAPI server
│   ├── app/
│   │   ├── main.py           app + background "duel closer"
│   │   ├── models.py         database tables
│   │   ├── routers/          API routes
│   │   ├── services/         image pipeline, matchmaking/voting, Elo ranks
│   │   └── seed.py           questions + starter fighters
│   └── tests/
└── docker-compose.yml        API + PostgreSQL
```

---

## 1. Run the server

Needs **Python 3.11+**.

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

- API docs (try every route in the browser): http://localhost:8000/docs
- On first start it creates the database, 10 duel questions, 12 **starter fighters**
  (bots with drawn outfits) and 8 open duels, so the app is never empty.

**Better avatars (optional):** the server works without these, but they improve the cut-out a lot:

```bash
pip install rembg onnxruntime   # much better background removal
pip install mediapipe           # precise neck/shoulder detection
```

**Market demo mode:** duels close after **5 votes or 2 minutes**, and bot judges add votes:

```bash
DEMO_MODE=1 uvicorn app.main:app --host 0.0.0.0 --port 8000
# Windows PowerShell:  $env:DEMO_MODE=1; uvicorn app.main:app --host 0.0.0.0 --port 8000
```

**Demo rank (be a Mannequin with people above and below you):**

```bash
python demo_setup.py          # you -> 1550 pts (Mannequin), starter fighters spread over all leagues
python demo_setup.py 1250     # or any other number of points
```

New players can also start higher: `START_POINTS=1550 uvicorn app.main:app ...`

**Tests:** `pip install -r requirements-dev.txt` then `pytest`

**With Docker + PostgreSQL:** `docker compose up --build` (from the repo root)

---

## 2. Run the app

Needs **Flutter 3.24 or newer** (`flutter --version`).

```bash
cd app
python3 tool/setup_platforms.py    # once: creates android/ + ios/ and adds camera + http permissions
flutter pub get
flutter run --dart-define=API_BASE=http://10.0.2.2:8000
```

Which `API_BASE` to use:

| Where the app runs | API_BASE |
|---|---|
| Android emulator | `http://10.0.2.2:8000` (default) |
| iOS simulator | `http://localhost:8000` |
| Your real phone | `http://<your computer's Wi-Fi IP>:8000` (phone + computer on the same Wi-Fi) |

Find your IP: Mac `ipconfig getifaddr en0` · Windows `ipconfig` (IPv4 address).

**Demo buttons for the market** ("Demo: end duel now" on the live duel screen):

```bash
flutter run --dart-define=API_BASE=http://<ip>:8000 --dart-define=DEMO_CONTROLS=true
```

> The camera does not work on the iOS simulator. Use a real phone, or the
> **Gallery** button with a full-body photo.

---

## 3. Put it on GitHub

```bash
cd runway-duel
git init
git add .
git commit -m "Runway Duel: Flutter app + FastAPI server"
git branch -M main
git remote add origin https://github.com/<your-username>/runway-duel.git
git push -u origin main
```

(Create the empty repo on GitHub first, without a README, so the push doesn't clash.)

---

## How it works

### The flow
1. **Welcome**: a mini duel animates in so people *see* the idea
2. **Camera**: body outline + **5-second self-timer** (put the phone down, step back) or pick from gallery
3. **Processing**: the server builds the avatar; the app shows the steps
4. **Meet your fighter**: pick a head (5 styles) + name
5. **Fighter ready** (first time only): celebration + "How a duel works" in 3 steps → first duel
6. **Tabs: Home · Judge · Duel · Ranks · Me**
   - **Judge**: Tinder-style **swipe voting** (left = A wins, right = B wins), WINNER stamp while dragging, tap buttons as backup
   - **After voting**: the vote split grows, "You agree with X%" counts up, judge points + streak
   - **Duel**: jumps straight to your live duel (updates every 4 seconds)
   - **Result**: winner bounces with a crown, loser faints, points count up
   - **Ranks**: Duolingo-style leagues. Trophies scroll sideways with your league in the middle; leagues you reached show their players, higher ones are locked

### Server side
| Part | What it does |
|---|---|
| **Avatar pipeline** (`services/image_pipeline.py`) | cut out the person → find the neck → **delete the head/face** → resize → cartoon filter (flat colours + Ink outlines) → save body PNG → **delete the original photo** |
| **Matchmaking** (`services/duels.py`) | pairs players with a similar Elo rating, never the same pair twice in a row, random question |
| **Voting rules** | one vote per user per duel, no voting on your own duel, too-fast or always-the-same-side votes are ignored |
| **Duel closer** (`main.py`) | background loop: closes duels at 20 votes or 1 hour (demo: 5 votes / 2 min) |
| **Ranks** (`services/ranks.py`) | Elo rating, rank titles Laundry Pile → Thrift Bin → Mannequin → Fashion Goblin → Runway Menace |
| **Judging** | +5 judge points per vote, +10 bonus if you picked the winner, judge streak + judge rank |
| **Rivals** | lose to the same player twice → they become your **Nemesis** |
| **Reports** | reported photos are hidden until checked |

### Animations (from the voting animation research)
| Where | How |
|---|---|
| Swipe voting card | `flutter_card_swiper` (Tinder style) + WINNER stamp from the drag percentage |
| Vote haptics | `HapticFeedback` (light on vote, heavy on win/lose, ticks on the timer) |
| Vote split + counters | `TweenAnimationBuilder` (Instagram-poll-style reveal) |
| Page + tab changes | `animations` package: SharedAxis (pages), FadeThrough (tabs), OpenContainer (duel rows) |
| Pops, bounces, shakes | `flutter_animate` |
| Avatar | head bobbles separately from the body; win = bounce + smug face, lose = faint + x x eyes |
| Announcer bird | placeholder widget, ready to swap for a **Rive** state machine later (could-have) |

### Your drawings
The avatar is **two layers**: the body (from the server) + a drawn head (in the app).
Drop your PNGs into `app/assets/heads/` and `app/assets/faces/`, and they replace
the placeholder drawings automatically. The size and naming rules are in the README files in those folders.

The style guide is in `backend/app/config.py` (`LINE_PX`, `LINE_COLOR_HEX`) and
`app/lib/theme/app_colors.dart`. Keep your drawings in the same Ink colour.

---

## API overview

All routes except `POST /users` need the header `X-User-Token: <token>`.

| Method | Route | What |
|---|---|---|
| POST | `/users` | create a player, returns the token |
| GET | `/me` | player, active fighter, nemeses |
| POST | `/fighters` | upload outfit photo (multipart `photo`) |
| GET / PATCH | `/fighters/{id}` | status, or change name / head |
| POST | `/duels/find` | matchmaking |
| GET | `/duels/mine` | your duels |
| GET | `/duels/to-judge` | strangers' duels to vote on (anonymous) |
| GET | `/duels/{id}` | one duel |
| POST | `/duels/{id}/vote` | `{"pick": "a" or "b"}` |
| POST | `/duels/{id}/close` | demo mode only |
| GET | `/leaderboard` | leagues per rank: unlocked ones list their players |
| GET | `/categories` | duel questions |
| POST | `/reports` | report a photo |

## Not in this version (ideas for later)
- Push notifications (Firebase Cloud Messaging) instead of the app checking every few seconds
- Rive animation for the announcer bird
- Real accounts / login (now: a random token per phone)
- Blind Stylist mode
