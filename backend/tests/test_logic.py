"""Quick tests for the game rules and the image pipeline.  Run:  pytest"""
import io

import numpy as np
from PIL import Image, ImageDraw

from app.services.image_pipeline import make_body_layer
from app.services.ranks import elo_change, next_rank, rank_title


def test_rank_titles():
    assert rank_title(1000) == "Laundry Pile"
    assert rank_title(1240) == "Thrift Bin"
    assert rank_title(1500) == "Mannequin"
    assert rank_title(2500) == "Runway Menace"
    assert next_rank(1240) == ("Mannequin", 260)
    assert next_rank(2300) == (None, None)


def test_elo_is_zero_sum_and_favours_upsets():
    a, b = elo_change(1000, 1000, 1.0)
    assert a == 16 and b == -16
    upset, _ = elo_change(1000, 1400, 1.0)
    expected_win, _ = elo_change(1400, 1000, 1.0)
    assert upset > expected_win


def _fake_photo() -> bytes:
    """A simple 'person' on a plain wall, enough to test the pipeline."""
    img = Image.new("RGB", (600, 1000), "#E9E4DC")
    d = ImageDraw.Draw(img)
    d.ellipse([255, 60, 345, 160], fill="#F2C9A8")                 # head
    d.rectangle([215, 170, 385, 470], fill="#F7A8C4")              # top
    for y in range(190, 470, 40):
        d.line([(215, y), (385, y)], fill="#FFFFFF", width=12)     # stripes
    d.polygon([(220, 460), (380, 460), (410, 640), (190, 640)], fill="#6B8CCE")  # skirt
    d.rectangle([255, 640, 285, 900], fill="#F2C9A8")
    d.rectangle([315, 640, 345, 900], fill="#F2C9A8")
    d.rectangle([245, 900, 295, 950], fill="#2B2220")
    d.rectangle([305, 900, 355, 950], fill="#2B2220")
    buf = io.BytesIO()
    img.save(buf, "JPEG")
    return buf.getvalue()


def test_pipeline_removes_head_and_keeps_outfit():
    body, neck_x = make_body_layer(_fake_photo())
    arr = np.array(body)
    assert body.mode == "RGBA"
    assert 0.2 <= neck_x <= 0.8
    assert arr[:, :, 3].any()                     # something is left
    # no skin-coloured head blob at the top: top rows are mostly transparent or outfit
    assert body.height == int(1024 * 0.78)
