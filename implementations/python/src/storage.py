from pathlib import Path
from .types import GameMode


def _score_path(base_dir: Path, mode: GameMode) -> Path:
    fname = "highscore.txt" if mode == GameMode.WRAP else "highscore_walls.txt"
    return base_dir / fname


def load_high_score(base_dir: Path, mode: GameMode) -> int:
    try:
        val = int(_score_path(base_dir, mode).read_text(encoding="utf-8").strip())
        return val if val >= 0 else 0
    except (OSError, ValueError):
        return 0


def save_high_score(base_dir: Path, mode: GameMode, score: int) -> None:
    if score < 0:
        return
    try:
        _score_path(base_dir, mode).write_text(str(score), encoding="utf-8")
    except OSError:
        pass
