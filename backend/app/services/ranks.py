"""Rank titles and Elo rating."""
from ..config import ELO_K

# (minimum points, title) — lowest first
RANKS = [
    (0, "Laundry Pile"),
    (1100, "Thrift Bin"),
    (1500, "Mannequin"),
    (1800, "Fashion Goblin"),
    (2200, "Runway Menace"),
]

JUDGE_RANKS = [
    (0, "Fashion Intern"),
    (50, "Fashion Critic"),
    (250, "Style Detective"),
    (750, "Head Judge"),
]


def rank_title(points: int) -> str:
    title = RANKS[0][1]
    for minimum, name in RANKS:
        if points >= minimum:
            title = name
    return title


def next_rank(points: int) -> tuple[str | None, int | None]:
    """Return (next title, points still needed), or (None, None) at the top."""
    for minimum, name in RANKS:
        if points < minimum:
            return name, minimum - points
    return None, None


def judge_title(points: int) -> str:
    title = JUDGE_RANKS[0][1]
    for minimum, name in JUDGE_RANKS:
        if points >= minimum:
            title = name
    return title


def expected_score(rating_a: int, rating_b: int) -> float:
    return 1 / (1 + 10 ** ((rating_b - rating_a) / 400))


def elo_change(rating_a: int, rating_b: int, score_a: float) -> tuple[int, int]:
    """Points change for A and B. score_a: 1 = A won, 0 = A lost, 0.5 = draw."""
    exp_a = expected_score(rating_a, rating_b)
    change_a = round(ELO_K * (score_a - exp_a))
    return change_a, -change_a
