import math
from collections import deque
import pyray as pr

from .types import (
    BASE_STEP_SEC,
    BONUS_LIFETIME_SEC,
    CELL_SIZE,
    GRID_COLS,
    GRID_ROWS,
    MAX_PARTICLES,
    MAX_POPUPS,
    MIN_STEP_SEC,
    SPEED_ACCEL_PER_APPLE,
    Cell,
    Direction,
    FloatingText,
    GameMode,
    Particle,
    Segment,
    StepEvents,
)


def _is_opposite(a: Direction, b: Direction) -> bool:
    return (
        (a == Direction.LEFT and b == Direction.RIGHT)
        or (a == Direction.RIGHT and b == Direction.LEFT)
        or (a == Direction.UP and b == Direction.DOWN)
        or (a == Direction.DOWN and b == Direction.UP)
    )


def _rand_float() -> float:
    return pr.get_random_value(0, 1000) / 1000.0


class SnakeWorld:
    def __init__(self) -> None:
        self.mode = GameMode.WRAP
        self.head = Segment(GRID_COLS // 2, GRID_ROWS // 2, Direction.STOP)
        self.tail: list[Segment] = []
        self.dir_queue: deque[Direction] = deque(maxlen=2)
        self.fruit = Cell()
        self.bonus_fruit = Cell()
        self.bonus_active = False
        self.bonus_timer = 0.0
        self.score = 0
        self.apples_eaten = 0
        self.step_interval = BASE_STEP_SEC
        self.step_timer = 0.0
        self.elapsed_time = 0.0
        self.shake_timer = 0.0
        self.particles: list[Particle] = []
        self.popups: list[FloatingText] = []
        self.reset(GameMode.WRAP)

    def reset(self, mode: GameMode) -> None:
        self.mode = mode
        self.head = Segment(GRID_COLS // 2, GRID_ROWS // 2, Direction.STOP)
        self.tail = [
            Segment(self.head.x, self.head.y + 1, Direction.UP),
            Segment(self.head.x, self.head.y + 2, Direction.UP),
        ]
        self.dir_queue.clear()
        self.score = 0
        self.apples_eaten = 0
        self.step_interval = BASE_STEP_SEC
        self.step_timer = 0.0
        self.elapsed_time = 0.0
        self.shake_timer = 0.0
        self.bonus_active = False
        self.bonus_timer = 0.0
        self.particles.clear()
        self.popups.clear()
        self._spawn_fruit()

    def _is_cell_occupied(
        self, x: int, y: int, include_head: bool, ignore_last_tail: bool
    ) -> bool:
        if include_head and self.head.x == x and self.head.y == y:
            return True
        limit = len(self.tail) - 1 if (ignore_last_tail and self.tail) else len(self.tail)
        return any(seg.x == x and seg.y == y for seg in self.tail[:limit])

    def _find_free_cell(self, avoid_fruit: bool, avoid_bonus: bool) -> Cell | None:
        free: list[Cell] = []
        for y in range(GRID_ROWS):
            for x in range(GRID_COLS):
                if self._is_cell_occupied(x, y, True, False):
                    continue
                if avoid_fruit and self.fruit.x == x and self.fruit.y == y:
                    continue
                if avoid_bonus and self.bonus_active and self.bonus_fruit.x == x and self.bonus_fruit.y == y:
                    continue
                free.append(Cell(x, y))
        if not free:
            return None
        return free[pr.get_random_value(0, len(free) - 1)]

    def _spawn_fruit(self) -> None:
        cell = self._find_free_cell(False, True)
        if cell is not None:
            self.fruit = cell

    def _spawn_bonus_fruit(self) -> None:
        cell = self._find_free_cell(True, False)
        if cell is not None:
            self.bonus_fruit = cell
            self.bonus_active = True
            self.bonus_timer = BONUS_LIFETIME_SEC

    def queue_direction(self, next_dir: Direction) -> None:
        if next_dir == Direction.STOP or len(self.dir_queue) >= 2:
            return
        effective = self.dir_queue[-1] if self.dir_queue else self.head.dir
        if effective == Direction.STOP and next_dir == Direction.DOWN:
            return
        if next_dir == effective or _is_opposite(next_dir, effective):
            return
        self.dir_queue.append(next_dir)

    def _spawn_particles(
        self, gx: int, gy: int, r: int, g: int, b: int, count: int
    ) -> None:
        cx = (gx + 0.5) * CELL_SIZE
        cy = (gy + 0.5) * CELL_SIZE
        for _ in range(count):
            if len(self.particles) >= MAX_PARTICLES:
                break
            angle = _rand_float() * 2.0 * math.pi
            speed = 55.0 + _rand_float() * 145.0
            max_life = 0.28 + _rand_float() * 0.28
            self.particles.append(
                Particle(
                    x=cx,
                    y=cy,
                    vx=math.cos(angle) * speed,
                    vy=math.sin(angle) * speed,
                    life=max_life,
                    max_life=max_life,
                    radius=2.0 + _rand_float() * 3.5,
                    r=r,
                    g=g,
                    b=b,
                )
            )

    def _spawn_popup(self, gx: int, gy: int, points: int, is_bonus: bool) -> None:
        if len(self.popups) >= MAX_POPUPS:
            return
        self.popups.append(
            FloatingText(
                x=(gx + 0.5) * CELL_SIZE,
                y=(gy + 0.2) * CELL_SIZE,
                vy=-38.0,
                life=0.75,
                max_life=0.75,
                points=points,
                is_bonus=is_bonus,
            )
        )

    def _update_visual_fx(self, dt: float) -> None:
        alive_p: list[Particle] = []
        for p in self.particles:
            p.x += p.vx * dt
            p.y += p.vy * dt
            p.vx *= 0.94
            p.vy *= 0.94
            p.life -= dt
            if p.life > 0.0:
                alive_p.append(p)
        self.particles = alive_p

        alive_ft: list[FloatingText] = []
        for ft in self.popups:
            ft.y += ft.vy * dt
            ft.life -= dt
            if ft.life > 0.0:
                alive_ft.append(ft)
        self.popups = alive_ft

        if self.shake_timer > 0.0:
            self.shake_timer = max(0.0, self.shake_timer - dt)

    def _step_once(self) -> StepEvents:
        ev = StepEvents()
        step_dir = self.dir_queue.popleft() if self.dir_queue else self.head.dir
        if step_dir == Direction.STOP:
            return ev

        nx, ny = self.head.x, self.head.y
        if step_dir == Direction.LEFT:
            nx -= 1
        elif step_dir == Direction.RIGHT:
            nx += 1
        elif step_dir == Direction.UP:
            ny -= 1
        elif step_dir == Direction.DOWN:
            ny += 1

        if self.mode == GameMode.WALLS:
            if nx < 0 or nx >= GRID_COLS or ny < 0 or ny >= GRID_ROWS:
                ev.crashed = True
                self.shake_timer = 0.28
                self._spawn_particles(self.head.x, self.head.y, 255, 70, 60, 22)
                return ev
        else:
            nx = (nx + GRID_COLS) % GRID_COLS
            ny = (ny + GRID_ROWS) % GRID_ROWS

        will_eat_fruit = nx == self.fruit.x and ny == self.fruit.y
        will_eat_bonus = self.bonus_active and nx == self.bonus_fruit.x and ny == self.bonus_fruit.y
        will_grow = will_eat_fruit or will_eat_bonus

        if self._is_cell_occupied(nx, ny, False, not will_grow):
            ev.crashed = True
            self.shake_timer = 0.28
            self._spawn_particles(self.head.x, self.head.y, 255, 70, 60, 22)
            return ev

        self.head.dir = step_dir
        prev_x, prev_y, prev_dir = self.head.x, self.head.y, self.head.dir
        old_last = self.tail[-1]
        old_last_x, old_last_y = old_last.x, old_last.y

        self.head.x = nx
        self.head.y = ny

        for i in range(len(self.tail) - 1, 0, -1):
            self.tail[i].x = self.tail[i - 1].x
            self.tail[i].y = self.tail[i - 1].y
            self.tail[i].dir = self.tail[i - 1].dir
        self.tail[0].x = prev_x
        self.tail[0].y = prev_y
        self.tail[0].dir = prev_dir

        if will_grow:
            self.tail.append(Segment(old_last_x, old_last_y, self.tail[-1].dir))

        if will_eat_fruit:
            ev.ate_fruit = True
            self.score += 10
            self.apples_eaten += 1
            self._spawn_particles(nx, ny, 255, 75, 55, 14)
            self._spawn_popup(nx, ny, 10, False)
            self.step_interval = max(
                MIN_STEP_SEC, BASE_STEP_SEC - self.apples_eaten * SPEED_ACCEL_PER_APPLE
            )
            if 1 + len(self.tail) >= GRID_COLS * GRID_ROWS:
                ev.won = True
                self._spawn_particles(nx, ny, 255, 220, 60, 32)
                return ev
            self._spawn_fruit()
            if not self.bonus_active and (self.apples_eaten % 5 == 0):
                self._spawn_bonus_fruit()

        if will_eat_bonus:
            ev.ate_bonus = True
            self.score += 30
            self.bonus_active = False
            self._spawn_particles(nx, ny, 255, 215, 45, 20)
            self._spawn_popup(nx, ny, 30, True)

        return ev

    def update(self, dt: float, is_playing: bool) -> StepEvents:
        self.elapsed_time += dt
        self._update_visual_fx(dt)
        if not is_playing:
            return StepEvents()

        if self.bonus_active:
            self.bonus_timer -= dt
            if self.bonus_timer <= 0.0:
                self.bonus_active = False

        if self.head.dir == Direction.STOP:
            if self.dir_queue:
                self.step_timer = 0.0
                return self._step_once()
            return StepEvents()

        self.step_timer += dt
        if self.step_timer >= self.step_interval:
            self.step_timer -= self.step_interval
            return self._step_once()
        return StepEvents()

    def speed_percent(self) -> int:
        if self.head.dir == Direction.STOP:
            return 0
        num = BASE_STEP_SEC - self.step_interval
        den = BASE_STEP_SEC - MIN_STEP_SEC
        pct = int(100.0 * (0.25 + 0.75 * (num / den)))
        return max(0, min(100, pct))
