import logging
import uuid

from fastapi import APIRouter, BackgroundTasks, Depends, File, Form, HTTPException, UploadFile
from pydantic import BaseModel, Field
from sqlalchemy import update
from sqlalchemy.orm import Session

from ..auth import current_user
from ..config import MEDIA_DIR
from ..database import SessionLocal, get_db
from ..models import Fighter, User
from ..serializers import fighter_json
from ..services.image_pipeline import NoFullBody, make_body_layer

router = APIRouter(prefix="/fighters", tags=["fighters"])
log = logging.getLogger("runway.fighters")

HEAD_STYLES = {"classic", "cat_ears", "frog_hat", "sleepy", "dramatic"}
MAX_UPLOAD_BYTES = 15 * 1024 * 1024


class FighterUpdate(BaseModel):
    name: str | None = Field(default=None, max_length=40)
    head_style: str | None = None


def process_fighter(fighter_id: int, upload_path: str) -> None:
    """Background job: photo -> body layer. Runs after the upload request returned."""
    db = SessionLocal()
    path = MEDIA_DIR / upload_path
    try:
        fighter = db.get(Fighter, fighter_id)
        body, neck_x = make_body_layer(path.read_bytes())
        out = f"avatars/fighter_{fighter_id}_{uuid.uuid4().hex[:8]}.png"
        body.save(MEDIA_DIR / out)
        fighter.body_path = out
        fighter.neck_x = neck_x
        fighter.neck_y = 0.0  # the body image starts at the neck
        fighter.status = "ready"
        fighter.error = None
        # Only one active fighter per user
        db.execute(update(Fighter)
                   .where(Fighter.user_id == fighter.user_id, Fighter.id != fighter.id)
                   .values(is_active=False))
    except NoFullBody as exc:
        fighter.status, fighter.error = "failed", str(exc)
    except Exception as exc:  # pragma: no cover
        log.exception("processing failed")
        fighter.status, fighter.error = "failed", "Something went wrong, please try another photo."
    finally:
        db.commit()
        db.close()
        path.unlink(missing_ok=True)  # privacy: never keep the original photo


@router.post("")
async def upload_photo(
    background: BackgroundTasks,
    photo: UploadFile = File(...),
    head_style: str = Form("classic"),
    user: User = Depends(current_user),
    db: Session = Depends(get_db),
):
    raw = await photo.read()
    if len(raw) > MAX_UPLOAD_BYTES:
        raise HTTPException(413, "Photo is too big (max 15 MB).")
    if not raw:
        raise HTTPException(400, "Empty photo.")

    fighter = Fighter(user_id=user.id, name=user.nickname,
                      head_style=head_style if head_style in HEAD_STYLES else "classic")
    db.add(fighter)
    db.commit()
    db.refresh(fighter)

    upload_path = f"uploads/{uuid.uuid4().hex}.img"
    (MEDIA_DIR / upload_path).write_bytes(raw)
    background.add_task(process_fighter, fighter.id, upload_path)
    return fighter_json(fighter)


@router.get("/{fighter_id}")
def get_fighter(fighter_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    fighter = db.get(Fighter, fighter_id)
    if fighter is None:
        raise HTTPException(404, "Fighter not found.")
    return fighter_json(fighter, anonymous=fighter.user_id != user.id)


@router.patch("/{fighter_id}")
def update_fighter(fighter_id: int, body: FighterUpdate,
                   user: User = Depends(current_user), db: Session = Depends(get_db)):
    fighter = db.get(Fighter, fighter_id)
    if fighter is None or fighter.user_id != user.id:
        raise HTTPException(404, "Fighter not found.")
    if body.head_style is not None:
        if body.head_style not in HEAD_STYLES:
            raise HTTPException(400, f"Unknown head style. Pick one of {sorted(HEAD_STYLES)}.")
        fighter.head_style = body.head_style
    if body.name:
        fighter.name = body.name.strip()
        user.nickname = fighter.name  # fighter name = player name
    db.commit()
    return fighter_json(fighter)
