from dataclasses import dataclass
from enum import IntEnum

GRID_COLS = 20
GRID_ROWS = 20
CELL_SIZE = 30
BOARD_SIZE = GRID_COLS * CELL_SIZE  # 600
HUD_HEIGHT = 40
GAME_WIDTH = BOARD_SIZE
GAME_HEIGHT = BOARD_SIZE + HUD_HEIGHT  # 640

BASE_STEP_SEC = 0.145
MIN_STEP_SEC = 0.068
SPEED_ACCEL_PER_APPLE = 0.0022
BONUS_LIFETIME_SEC = 6.5
MAX_PARTICLES = 96
MAX_POPUPS = 16


class Direction(IntEnum):
    STOP = 0
    LEFT = 1
    RIGHT = 2
    UP = 3
    DOWN = 4


class GameMode(IntEnum):
    WRAP = 0
    WALLS = 1


class GameState(IntEnum):
    MENU = 0
    PLAYING = 1
    PAUSED = 2
    GAMEOVER = 3
    VICTORY = 4


@dataclass
class Segment:
    x: int
    y: int
    dir: Direction


@dataclass
class Cell:
    x: int = 0
    y: int = 0


@dataclass
class Particle:
    x: float
    y: float
    vx: float
    vy: float
    life: float
    max_life: float
    radius: float
    r: int
    g: int
    b: int


@dataclass
class FloatingText:
    x: float
    y: float
    vy: float
    life: float
    max_life: float
    points: int
    is_bonus: bool


@dataclass
class StepEvents:
    ate_fruit: bool = False
    ate_bonus: bool = False
    crashed: bool = False
    won: bool = False
