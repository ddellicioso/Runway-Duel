"""Turns an outfit photo into the BODY layer of a fighter.

Pipeline:  photo -> cut out person -> find neck -> remove head/face ->
           cartoon filter -> crop from the neck down -> save PNG

The real face never leaves this file: everything above the neck is thrown away
and the original upload is deleted afterwards. The app draws a cute head on top.

Optional extras (used automatically when installed):
  * rembg      -> much better background removal than the built-in GrabCut fallback
  * mediapipe  -> finds the shoulders precisely instead of the silhouette guess
"""
from __future__ import annotations

import io
import logging

import cv2
import numpy as np
from PIL import Image, ImageOps

from ..config import AVATAR_HEIGHT, COLOR_COUNT, LINE_COLOR_HEX, LINE_PX

log = logging.getLogger("runway.pipeline")

try:  # optional
    from rembg import remove as rembg_remove  # type: ignore
except Exception:  # pragma: no cover
    rembg_remove = None

try:  # optional
    import mediapipe as mp  # type: ignore
    _mp_pose = mp.solutions.pose  # type: ignore[attr-defined]
except Exception:  # pragma: no cover
    _mp_pose = None


class NoFullBody(ValueError):
    """Raised when we can't find a whole person in the photo."""


def _hex_to_bgr(hex_color: str) -> tuple[int, int, int]:
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return b, g, r


LINE_BGR = _hex_to_bgr(LINE_COLOR_HEX)


# ---------------------------------------------------------------- 1. load

def load_photo(raw: bytes, max_height: int = 1400) -> np.ndarray:
    """Bytes -> BGR image, rotated upright (phone EXIF) and not too big."""
    img = Image.open(io.BytesIO(raw))
    img = ImageOps.exif_transpose(img).convert("RGB")
    if img.height > max_height:
        img = img.resize((round(img.width * max_height / img.height), max_height), Image.LANCZOS)
    return cv2.cvtColor(np.array(img), cv2.COLOR_RGB2BGR)


# ---------------------------------------------------------------- 2. cut out

def person_mask(bgr: np.ndarray) -> np.ndarray:
    """0/255 mask of the person."""
    if rembg_remove is not None:
        rgba = rembg_remove(Image.fromarray(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)))
        alpha = np.array(rgba)[:, :, 3]
        return np.where(alpha > 128, 255, 0).astype(np.uint8)

    # Fallback: GrabCut, assuming the person stands in the middle of the frame
    # (the camera screen shows an outline so this is usually true).
    h, w = bgr.shape[:2]
    mask = np.zeros((h, w), np.uint8)
    rect = (int(w * 0.12), int(h * 0.02), int(w * 0.76), int(h * 0.96))
    bgd, fgd = np.zeros((1, 65), np.float64), np.zeros((1, 65), np.float64)
    cv2.grabCut(bgr, mask, rect, bgd, fgd, 5, cv2.GC_INIT_WITH_RECT)
    fg = np.where((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
    return _largest_blob(fg)


def _largest_blob(mask: np.ndarray) -> np.ndarray:
    count, labels, stats, _ = cv2.connectedComponentsWithStats(mask, 8)
    if count <= 1:
        return mask
    biggest = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    return np.where(labels == biggest, 255, 0).astype(np.uint8)


# ---------------------------------------------------------------- 3. find the neck

def find_neck(bgr: np.ndarray, mask: np.ndarray) -> tuple[int, int]:
    """(x, y) of the neck in pixels. Everything above y is removed."""
    if _mp_pose is not None:
        try:
            with _mp_pose.Pose(static_image_mode=True) as pose:
                res = pose.process(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB))
            if res.pose_landmarks:
                lm = res.pose_landmarks.landmark
                h, w = bgr.shape[:2]
                ls, rs = lm[11], lm[12]          # left / right shoulder
                nose = lm[0]
                sx = (ls.x + rs.x) / 2 * w
                sy = (ls.y + rs.y) / 2 * h
                ny = nose.y * h
                neck_y = int(sy - (sy - ny) * 0.35)  # a bit above the shoulders
                return int(sx), max(neck_y, 0)
        except Exception as exc:  # pragma: no cover
            log.warning("mediapipe failed, using silhouette guess: %s", exc)
    return _neck_from_silhouette(mask)


def _neck_from_silhouette(mask: np.ndarray) -> tuple[int, int]:
    """Guess the neck from the mask: the head is narrow, the shoulders are wide."""
    rows = np.where(mask.any(axis=1))[0]
    if len(rows) < 50:
        raise NoFullBody("No person found")
    top, bottom = int(rows[0]), int(rows[-1])
    height = bottom - top
    widths = (mask[top:bottom] > 0).sum(axis=1)

    head_rows = widths[int(height * 0.03):int(height * 0.09)]
    head_w = float(np.median(head_rows)) if len(head_rows) else 0.0
    neck = top + int(height * 0.15)  # default: ~1/7 of body height
    if head_w > 0:
        for i in range(int(height * 0.08), int(height * 0.30)):
            if widths[i] > head_w * 1.7:  # shoulders reached
                neck = top + i - int(height * 0.015)
                break

    xs = np.where(mask[neck] > 0)[0]
    neck_x = int(xs.mean()) if len(xs) else mask.shape[1] // 2
    return neck_x, neck


# ---------------------------------------------------------------- 4. cartoon filter

def cartoonify(bgr: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """Flat colours + thick Ink outlines, same style as the drawn heads."""
    smooth = bgr
    for _ in range(2):
        smooth = cv2.bilateralFilter(smooth, 9, 60, 60)

    # Fewer colours: k-means on a sample of the person's pixels only
    pixels = smooth[mask > 0].reshape(-1, 3).astype(np.float32)
    if len(pixels) > 30000:
        idx = np.random.default_rng(1).choice(len(pixels), 30000, replace=False)
        sample = pixels[idx]
    else:
        sample = pixels
    k = max(2, min(COLOR_COUNT, len(sample)))
    criteria = (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 20, 1.0)
    _, _, centers = cv2.kmeans(sample, k, None, criteria, 3, cv2.KMEANS_PP_CENTERS)
    flat_img = smooth.astype(np.float32).reshape(-1, 3)
    nearest = np.argmin(((flat_img[:, None, :] - centers[None, :, :]) ** 2).sum(axis=2), axis=1)
    flat = centers[nearest].reshape(bgr.shape).astype(np.uint8)

    # Slightly brighter + more saturated = cuter
    hsv = cv2.cvtColor(flat, cv2.COLOR_BGR2HSV).astype(np.float32)
    hsv[:, :, 1] = np.clip(hsv[:, :, 1] * 1.15, 0, 255)
    hsv[:, :, 2] = np.clip(hsv[:, :, 2] * 1.05 + 8, 0, 255)
    flat = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR)

    # Inner lines (folds, seams) + outer silhouette line, both in Ink
    gray = cv2.cvtColor(smooth, cv2.COLOR_BGR2GRAY)
    edges = cv2.Canny(cv2.medianBlur(gray, 7), 50, 140)
    edges[mask == 0] = 0
    kernel = np.ones((max(1, LINE_PX // 2), max(1, LINE_PX // 2)), np.uint8)
    inner = cv2.dilate(edges, kernel)
    outer = cv2.morphologyEx(mask, cv2.MORPH_GRADIENT, np.ones((LINE_PX, LINE_PX), np.uint8))
    flat[(inner > 0) | (outer > 0)] = LINE_BGR
    return flat


# ---------------------------------------------------------------- full pipeline

def make_body_layer(raw: bytes) -> tuple[Image.Image, float]:
    """Photo bytes -> (RGBA body image starting at the neck, neck_x 0..1)."""
    bgr = load_photo(raw)
    mask = person_mask(bgr)

    ys, xs = np.where(mask > 0)
    if len(ys) == 0:
        raise NoFullBody("We can't see you in the photo, try again!")
    person_h = ys.max() - ys.min()
    if person_h < bgr.shape[0] * 0.5:
        raise NoFullBody("We can't see your whole outfit, step back a bit!")

    neck_x, neck_y = find_neck(bgr, mask)

    # Remove the head + face completely
    mask[:neck_y, :] = 0
    ys, xs = np.where(mask > 0)
    if len(ys) == 0:
        raise NoFullBody("We can't see your whole outfit, step back a bit!")

    # Crop to the body (from the neck down) with a small margin
    pad = 12
    x0, x1 = max(int(xs.min()) - pad, 0), min(int(xs.max()) + pad, bgr.shape[1])
    y0, y1 = neck_y, min(int(ys.max()) + pad, bgr.shape[0])
    body, body_mask = bgr[y0:y1, x0:x1], mask[y0:y1, x0:x1]

    # Resize BEFORE the filter, so outlines are always LINE_PX thick
    target_h = int(AVATAR_HEIGHT * 0.78)  # the body part of a 1024 px avatar
    target_w = max(1, round(body.shape[1] * target_h / body.shape[0]))
    body = cv2.resize(body, (target_w, target_h), interpolation=cv2.INTER_AREA)
    body_mask = cv2.resize(body_mask, (target_w, target_h), interpolation=cv2.INTER_NEAREST)

    cartoon = cartoonify(body, body_mask)
    rgba = cv2.cvtColor(cartoon, cv2.COLOR_BGR2RGBA)
    rgba[:, :, 3] = body_mask

    neck_x_rel = (neck_x - x0) / max(1, (x1 - x0))
    return Image.fromarray(rgba), float(np.clip(neck_x_rel, 0.2, 0.8))
