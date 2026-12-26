use std::collections::VecDeque;
use std::f32::consts::PI;

use raylib::prelude::RaylibHandle;

use crate::types::{
    Cell, Direction, FloatingText, GameMode, Particle, Segment, StepEvents, BASE_STEP_SEC,
    BONUS_LIFETIME_SEC, CELL_SIZE, GRID_COLS, GRID_ROWS, MAX_PARTICLES, MAX_POPUPS, MIN_STEP_SEC,
    SPEED_ACCEL_PER_APPLE,
};

fn is_opposite(a: Direction, b: Direction) -> bool {
    matches!(
        (a, b),
        (Direction::Left, Direction::Right)
            | (Direction::Right, Direction::Left)
            | (Direction::Up, Direction::Down)
            | (Direction::Down, Direction::Up)
    )
}

pub struct SnakeWorld {
    pub mode: GameMode,
    pub head: Segment,
    pub tail: Vec<Segment>,
    dir_queue: VecDeque<Direction>,
    pub fruit: Cell,
    pub bonus_fruit: Cell,
    pub bonus_active: bool,
    pub bonus_timer: f32,
    pub score: i32,
    pub apples_eaten: i32,
    pub step_interval: f32,
    step_timer: f32,
    pub elapsed_time: f32,
    pub shake_timer: f32,
    pub particles: Vec<Particle>,
    pub popups: Vec<FloatingText>,
}

impl SnakeWorld {
    pub fn new(rl: &RaylibHandle) -> Self {
        let mut world = Self {
            mode: GameMode::Wrap,
            head: Segment {
                x: GRID_COLS / 2,
                y: GRID_ROWS / 2,
                dir: Direction::Stop,
            },
            tail: Vec::with_capacity((GRID_COLS * GRID_ROWS) as usize),
            dir_queue: VecDeque::with_capacity(2),
            fruit: Cell::default(),
            bonus_fruit: Cell::default(),
            bonus_active: false,
            bonus_timer: 0.0,
            score: 0,
            apples_eaten: 0,
            step_interval: BASE_STEP_SEC,
            step_timer: 0.0,
            elapsed_time: 0.0,
            shake_timer: 0.0,
            particles: Vec::with_capacity(MAX_PARTICLES),
            popups: Vec::with_capacity(MAX_POPUPS),
        };
        world.reset(GameMode::Wrap, rl);
        world
    }

    pub fn reset(&mut self, mode: GameMode, rl: &RaylibHandle) {
        self.mode = mode;
        self.head = Segment {
            x: GRID_COLS / 2,
            y: GRID_ROWS / 2,
            dir: Direction::Stop,
        };
        self.tail.clear();
        self.tail.push(Segment {
            x: self.head.x,
            y: self.head.y + 1,
            dir: Direction::Up,
        });
        self.tail.push(Segment {
            x: self.head.x,
            y: self.head.y + 2,
            dir: Direction::Up,
        });
        self.dir_queue.clear();
        self.score = 0;
        self.apples_eaten = 0;
        self.step_interval = BASE_STEP_SEC;
        self.step_timer = 0.0;
        self.elapsed_time = 0.0;
        self.shake_timer = 0.0;
        self.bonus_active = false;
        self.bonus_timer = 0.0;
        self.particles.clear();
        self.popups.clear();
        self.spawn_fruit(rl);
    }

    fn is_cell_occupied(&self, x: i32, y: i32, include_head: bool, ignore_last_tail: bool) -> bool {
        if include_head && self.head.x == x && self.head.y == y {
            return true;
        }
        let limit = if ignore_last_tail && !self.tail.is_empty() {
            self.tail.len() - 1
        } else {
            self.tail.len()
        };
        self.tail[..limit].iter().any(|s| s.x == x && s.y == y)
    }

    fn find_free_cell(&self, avoid_fruit: bool, avoid_bonus: bool, rl: &RaylibHandle) -> Option<Cell> {
        let mut free = Vec::with_capacity((GRID_COLS * GRID_ROWS) as usize);
        for y in 0..GRID_ROWS {
            for x in 0..GRID_COLS {
                if self.is_cell_occupied(x, y, true, false) {
                    continue;
                }
                if avoid_fruit && self.fruit.x == x && self.fruit.y == y {
                    continue;
                }
                if avoid_bonus && self.bonus_active && self.bonus_fruit.x == x && self.bonus_fruit.y == y {
                    continue;
                }
                free.push(Cell { x, y });
            }
        }
        if free.is_empty() {
            None
        } else {
            let idx: i32 = rl.get_random_value(0..(free.len() as i32));
            Some(free[idx as usize])
        }
    }

    fn spawn_fruit(&mut self, rl: &RaylibHandle) {
        if let Some(c) = self.find_free_cell(false, true, rl) {
            self.fruit = c;
        }
    }

    fn spawn_bonus_fruit(&mut self, rl: &RaylibHandle) {
        if let Some(c) = self.find_free_cell(true, false, rl) {
            self.bonus_fruit = c;
            self.bonus_active = true;
            self.bonus_timer = BONUS_LIFETIME_SEC;
        }
    }

    pub fn queue_direction(&mut self, next_dir: Direction) {
        if next_dir == Direction::Stop || self.dir_queue.len() >= 2 {
            return;
        }
        let effective = self.dir_queue.back().copied().unwrap_or(self.head.dir);
        if effective == Direction::Stop && next_dir == Direction::Down {
            return;
        }
        if next_dir == effective || is_opposite(next_dir, effective) {
            return;
        }
        self.dir_queue.push_back(next_dir);
    }

    fn spawn_particles(&mut self, gx: i32, gy: i32, r: u8, g: u8, b: u8, count: usize, rl: &RaylibHandle) {
        let cx = (gx as f32 + 0.5) * CELL_SIZE as f32;
        let cy = (gy as f32 + 0.5) * CELL_SIZE as f32;
        for _ in 0..count {
            if self.particles.len() >= MAX_PARTICLES {
                break;
            }
            let r0: i32 = rl.get_random_value(0..1001);
            let r1: i32 = rl.get_random_value(0..1001);
            let r2: i32 = rl.get_random_value(0..1001);
            let r3: i32 = rl.get_random_value(0..1001);
            let angle = (r0 as f32 / 1000.0) * 2.0 * PI;
            let speed = 55.0 + (r1 as f32 / 1000.0) * 145.0;
            let max_life = 0.28 + (r2 as f32 / 1000.0) * 0.28;
            self.particles.push(Particle {
                x: cx,
                y: cy,
                vx: angle.cos() * speed,
                vy: angle.sin() * speed,
                life: max_life,
                max_life,
                radius: 2.0 + (r3 as f32 / 1000.0) * 3.5,
                r,
                g,
                b,
            });
        }
    }

    fn spawn_popup(&mut self, gx: i32, gy: i32, points: i32, is_bonus: bool) {
        if self.popups.len() >= MAX_POPUPS {
            return;
        }
        self.popups.push(FloatingText {
            x: (gx as f32 + 0.5) * CELL_SIZE as f32,
            y: (gy as f32 + 0.2) * CELL_SIZE as f32,
            vy: -38.0,
            life: 0.75,
            max_life: 0.75,
            points,
            is_bonus,
        });
    }

    fn update_visual_fx(&mut self, dt: f32) {
        let mut i = 0;
        while i < self.particles.len() {
            let p = &mut self.particles[i];
            p.x += p.vx * dt;
            p.y += p.vy * dt;
            p.vx *= 0.94;
            p.vy *= 0.94;
            p.life -= dt;
            if p.life <= 0.0 {
                self.particles.swap_remove(i);
            } else {
                i += 1;
            }
        }

        let mut j = 0;
        while j < self.popups.len() {
            let ft = &mut self.popups[j];
            ft.y += ft.vy * dt;
            ft.life -= dt;
            if ft.life <= 0.0 {
                self.popups.swap_remove(j);
            } else {
                j += 1;
            }
        }

        if self.shake_timer > 0.0 {
            self.shake_timer = (self.shake_timer - dt).max(0.0);
        }
    }

    fn step_once(&mut self, rl: &RaylibHandle) -> StepEvents {
        let mut ev = StepEvents::default();
        let step_dir = self.dir_queue.pop_front().unwrap_or(self.head.dir);
        if step_dir == Direction::Stop {
            return ev;
        }

        let mut nx = self.head.x;
        let mut ny = self.head.y;
        match step_dir {
            Direction::Left => nx -= 1,
            Direction::Right => nx += 1,
            Direction::Up => ny -= 1,
            Direction::Down => ny += 1,
            Direction::Stop => {}
        }

        if self.mode == GameMode::Walls {
            if nx < 0 || nx >= GRID_COLS || ny < 0 || ny >= GRID_ROWS {
                ev.crashed = true;
                self.shake_timer = 0.28;
                self.spawn_particles(self.head.x, self.head.y, 255, 70, 60, 22, rl);
                return ev;
            }
        } else {
            nx = (nx + GRID_COLS) % GRID_COLS;
            ny = (ny + GRID_ROWS) % GRID_ROWS;
        }

        let will_eat_fruit = nx == self.fruit.x && ny == self.fruit.y;
        let will_eat_bonus = self.bonus_active && nx == self.bonus_fruit.x && ny == self.bonus_fruit.y;
        let will_grow = will_eat_fruit || will_eat_bonus;

        if self.is_cell_occupied(nx, ny, false, !will_grow) {
            ev.crashed = true;
            self.shake_timer = 0.28;
            self.spawn_particles(self.head.x, self.head.y, 255, 70, 60, 22, rl);
            return ev;
        }

        self.head.dir = step_dir;
        let prev_head = self.head;
        let old_last = *self.tail.last().unwrap();

        self.head.x = nx;
        self.head.y = ny;

        for k in (1..self.tail.len()).rev() {
            self.tail[k] = self.tail[k - 1];
        }
        self.tail[0] = prev_head;

        if will_grow {
            self.tail.push(Segment {
                x: old_last.x,
                y: old_last.y,
                dir: self.tail.last().unwrap().dir,
            });
        }

        if will_eat_fruit {
            ev.ate_fruit = true;
            self.score += 10;
            self.apples_eaten += 1;
            self.spawn_particles(nx, ny, 255, 75, 55, 14, rl);
            self.spawn_popup(nx, ny, 10, false);
            self.step_interval = (BASE_STEP_SEC - self.apples_eaten as f32 * SPEED_ACCEL_PER_APPLE).max(MIN_STEP_SEC);

            if (1 + self.tail.len()) as i32 >= GRID_COLS * GRID_ROWS {
                ev.won = true;
                self.spawn_particles(nx, ny, 255, 220, 60, 32, rl);
                return ev;
            }
            self.spawn_fruit(rl);
            if !self.bonus_active && self.apples_eaten % 5 == 0 {
                self.spawn_bonus_fruit(rl);
            }
        }

        if will_eat_bonus {
            ev.ate_bonus = true;
            self.score += 30;
            self.bonus_active = false;
            self.spawn_particles(nx, ny, 255, 215, 45, 20, rl);
            self.spawn_popup(nx, ny, 30, true);
        }

        ev
    }

    pub fn update(&mut self, dt: f32, is_playing: bool, rl: &RaylibHandle) -> StepEvents {
        self.elapsed_time += dt;
        self.update_visual_fx(dt);
        if !is_playing {
            return StepEvents::default();
        }

        if self.bonus_active {
            self.bonus_timer -= dt;
            if self.bonus_timer <= 0.0 {
                self.bonus_active = false;
            }
        }

        if self.head.dir == Direction::Stop {
            if !self.dir_queue.is_empty() {
                self.step_timer = 0.0;
                return self.step_once(rl);
            }
            return StepEvents::default();
        }

        self.step_timer += dt;
        if self.step_timer >= self.step_interval {
            self.step_timer -= self.step_interval;
            return self.step_once(rl);
        }
        StepEvents::default()
    }

    pub fn speed_percent(&self) -> i32 {
        if self.head.dir == Direction::Stop {
            return 0;
        }
        let num = BASE_STEP_SEC - self.step_interval;
        let den = BASE_STEP_SEC - MIN_STEP_SEC;
        let pct = (100.0 * (0.25 + 0.75 * (num / den))) as i32;
        pct.clamp(0, 100)
    }
}
