module snake::world;
import snake::types;
import raylib;
import std::math;

const usz MAX_PARTICLES = 128;
const usz MAX_POPUPS = 16;

struct SnakeWorld {
    GameMode mode;
    SnakeSegment head;
    SnakeSegment[types::MAX_CELLS] tail;
    int tail_len;

    FoodPoint fruit;
    FoodPoint bonus_fruit;
    bool bonus_active;
    float bonus_timer;
    float bonus_spawn_timer;

    Direction dir;
    Direction[2] input_queue;
    int input_count;

    int score;
    bool game_over;
    bool victory;
    float move_timer;
    float shake_timer;
    float elapsed_time;

    Particle[MAX_PARTICLES] particles;
    int particle_count;
    FloatingText[MAX_POPUPS] popups;
    int popup_count;
}

fn bool is_opposite(Direction a, Direction b) {
    return (a == Direction.LEFT && b == Direction.RIGHT) ||
           (a == Direction.RIGHT && b == Direction.LEFT) ||
           (a == Direction.UP && b == Direction.DOWN) ||
           (a == Direction.DOWN && b == Direction.UP);
}

fn void SnakeWorld.reset(&self, GameMode mode) {
    self.mode = mode;
    self.game_over = false;
    self.victory = false;
    self.dir = Direction.STOP;
    self.input_count = 0;
    self.score = 0;
    self.move_timer = 0.0f;
    self.shake_timer = 0.0f;
    self.elapsed_time = 0.0f;

    self.head = { types::CELL_COUNT / 2, types::CELL_COUNT / 2, Direction.STOP };
    self.tail[0] = { self.head.x, self.head.y + 1, Direction.UP };
    self.tail_len = 1;

    self.bonus_active = false;
    self.bonus_timer = 0.0f;
    self.bonus_spawn_timer = (float)raylib::get_random_value(types::BONUS_MIN_DELAY_SEC, types::BONUS_MAX_DELAY_SEC);

    self.particle_count = 0;
    self.popup_count = 0;

    if (!self.spawn_on_free_cell(&self.fruit, false)) {
        self.victory = true;
    }
}

fn void SnakeWorld.queue_direction(&self, Direction next) {
    if (next == Direction.STOP || self.game_over || self.victory) return;
    if (self.input_count >= 2) return;

    Direction ref_dir = (self.input_count > 0) ? self.input_queue[self.input_count - 1] : self.dir;

    // Tail starts directly below head at (head.x, head.y + 1), so disallow DOWN on first move.
    if (ref_dir == Direction.STOP && next == Direction.DOWN) return;
    if (next == ref_dir || is_opposite(next, ref_dir)) return;

    self.input_queue[self.input_count] = next;
    self.input_count++;
}

fn float SnakeWorld.move_interval(&self) {
    float val = types::BASE_MOVE_INTERVAL - (float)self.score * types::SPEED_STEP_PER_POINT;
    return (val < types::MIN_MOVE_INTERVAL) ? types::MIN_MOVE_INTERVAL : val;
}

fn float SnakeWorld.speed_percent(&self) {
    float denom = types::BASE_MOVE_INTERVAL - types::MIN_MOVE_INTERVAL;
    float t = 1.0f - (self.move_interval() - types::MIN_MOVE_INTERVAL) / denom;
    if (t < 0.0f) t = 0.0f;
    if (t > 1.0f) t = 1.0f;
    return t * 100.0f;
}

fn bool SnakeWorld.spawn_on_free_cell(&self, FoodPoint* out_point, bool exclude_fruit) {
    FoodPoint[types::MAX_CELLS] free_cells;
    int free_count = 0;

    for (int y = 0; y < types::CELL_COUNT; y++) {
        for (int x = 0; x < types::CELL_COUNT; x++) {
            if (self.head.x == x && self.head.y == y) continue;
            if (exclude_fruit && self.fruit.x == x && self.fruit.y == y) continue;

            bool occupied = false;
            for (int i = 0; i < self.tail_len; i++) {
                if (self.tail[i].x == x && self.tail[i].y == y) {
                    occupied = true;
                    break;
                }
            }
            if (!occupied) {
                free_cells[free_count] = { x, y };
                free_count++;
            }
        }
    }

    if (free_count == 0) return false;
    int idx = raylib::get_random_value(0, free_count - 1);
    *out_point = free_cells[idx];
    return true;
}

fn void SnakeWorld.spawn_burst(&self, int cell_x, int cell_y, char r, char g, char b, int count) {
    float cx = ((float)cell_x + 0.5f) * (float)types::CELL_SIZE;
    float cy = ((float)cell_y + 0.5f) * (float)types::CELL_SIZE;

    for (int i = 0; i < count; i++) {
        if (self.particle_count >= (int)MAX_PARTICLES) break;
        float ang = ((float)raylib::get_random_value(0, 6283)) / 1000.0f;
        float spd = (float)raylib::get_random_value(45, 145);
        float life = ((float)raylib::get_random_value(28, 52)) / 100.0f;
        float rad = ((float)raylib::get_random_value(22, 45)) / 10.0f;
        self.particles[self.particle_count] = {
            .x = cx,
            .y = cy,
            .vx = math::cos(ang) * spd,
            .vy = math::sin(ang) * spd,
            .life = life,
            .max_life = life,
            .radius = rad,
            .r = r,
            .g = g,
            .b = b
        };
        self.particle_count++;
    }
}

fn void SnakeWorld.spawn_popup(&self, int cell_x, int cell_y, int points, bool is_bonus) {
    if (self.popup_count >= (int)MAX_POPUPS) return;
    self.popups[self.popup_count] = {
        .x = ((float)cell_x + 0.5f) * (float)types::CELL_SIZE,
        .y = (float)(cell_y * types::CELL_SIZE),
        .life = 0.75f,
        .max_life = 0.75f,
        .points = points,
        .is_bonus = is_bonus
    };
    self.popup_count++;
}

fn void SnakeWorld.update(&self, float dt, StepEvents* events) {
    *events = {};
    self.elapsed_time += dt;

    if (self.shake_timer > 0.0f) {
        self.shake_timer -= dt;
        if (self.shake_timer < 0.0f) self.shake_timer = 0.0f;
    }

    for (int i = self.particle_count - 1; i >= 0; i--) {
        self.particles[i].x += self.particles[i].vx * dt;
        self.particles[i].y += self.particles[i].vy * dt;
        self.particles[i].vx *= 0.94f;
        self.particles[i].vy *= 0.94f;
        self.particles[i].life -= dt;
        if (self.particles[i].life <= 0.0f) {
            self.particles[i] = self.particles[self.particle_count - 1];
            self.particle_count--;
        }
    }

    for (int i = self.popup_count - 1; i >= 0; i--) {
        self.popups[i].y -= 28.0f * dt;
        self.popups[i].life -= dt;
        if (self.popups[i].life <= 0.0f) {
            self.popups[i] = self.popups[self.popup_count - 1];
            self.popup_count--;
        }
    }

    if (self.game_over || self.victory) return;
    if (self.dir == Direction.STOP && self.input_count == 0) return;

    if (self.dir != Direction.STOP) {
        if (!self.bonus_active) {
            self.bonus_spawn_timer -= dt;
            if (self.bonus_spawn_timer <= 0.0f) {
                if (self.spawn_on_free_cell(&self.bonus_fruit, true)) {
                    self.bonus_active = true;
                    self.bonus_timer = types::BONUS_LIFETIME_SEC;
                } else {
                    self.bonus_spawn_timer = (float)raylib::get_random_value(types::BONUS_MIN_DELAY_SEC, types::BONUS_MAX_DELAY_SEC);
                }
            }
        } else {
            self.bonus_timer -= dt;
            if (self.bonus_timer <= 0.0f) {
                self.bonus_active = false;
                self.bonus_spawn_timer = (float)raylib::get_random_value(types::BONUS_MIN_DELAY_SEC, types::BONUS_MAX_DELAY_SEC);
            }
        }
    }

    self.move_timer += dt;
    if (self.dir != Direction.STOP && self.move_timer < self.move_interval()) return;
    self.move_timer = 0.0f;

    if (self.input_count > 0) {
        self.dir = self.input_queue[0];
        for (int i = 1; i < self.input_count; i++) {
            self.input_queue[i - 1] = self.input_queue[i];
        }
        self.input_count--;
    }

    if (self.dir == Direction.STOP) return;

    int next_x = self.head.x;
    int next_y = self.head.y;
    switch (self.dir) {
        case Direction.LEFT:  next_x--;
        case Direction.RIGHT: next_x++;
        case Direction.UP:    next_y--;
        case Direction.DOWN:  next_y++;
        default: break;
    }

    if (self.mode == GameMode.WRAP) {
        if (next_x < 0) { next_x = types::CELL_COUNT - 1; }
        else if (next_x >= types::CELL_COUNT) { next_x = 0; }
        if (next_y < 0) { next_y = types::CELL_COUNT - 1; }
        else if (next_y >= types::CELL_COUNT) { next_y = 0; }
    } else {
        if (next_x < 0 || next_x >= types::CELL_COUNT || next_y < 0 || next_y >= types::CELL_COUNT) {
            self.game_over = true;
            self.shake_timer = 0.28f;
            events.crashed = true;
            self.spawn_burst(self.head.x, self.head.y, 235, 70, 70, 18);
            return;
        }
    }

    bool ate_fruit = (next_x == self.fruit.x && next_y == self.fruit.y);
    bool ate_bonus = (self.bonus_active && next_x == self.bonus_fruit.x && next_y == self.bonus_fruit.y);
    bool growing = ate_fruit || ate_bonus;

    self.head.dir = self.dir;
    SnakeSegment prev_tail_end = (self.tail_len > 0) ? self.tail[self.tail_len - 1] : self.head;
    SnakeSegment carry = self.head;
    for (int i = 0; i < self.tail_len; i++) {
        SnakeSegment tmp = self.tail[i];
        self.tail[i] = carry;
        carry = tmp;
    }
    if (growing && self.tail_len < types::MAX_CELLS) {
        self.tail[self.tail_len] = prev_tail_end;
        self.tail_len++;
    }

    self.head.x = next_x;
    self.head.y = next_y;

    for (int i = 0; i < self.tail_len; i++) {
        if (self.tail[i].x == self.head.x && self.tail[i].y == self.head.y) {
            self.game_over = true;
            self.shake_timer = 0.28f;
            events.crashed = true;
            self.spawn_burst(self.head.x, self.head.y, 235, 70, 70, 18);
            return;
        }
    }

    if (ate_fruit) {
        self.score += types::REGULAR_FRUIT_POINTS;
        events.ate_fruit = true;
        self.spawn_burst(self.fruit.x, self.fruit.y, 230, 55, 65, 14);
        self.spawn_popup(self.fruit.x, self.fruit.y, types::REGULAR_FRUIT_POINTS, false);
        if (!self.spawn_on_free_cell(&self.fruit, false)) {
            self.victory = true;
            events.won = true;
            return;
        }
    }

    if (ate_bonus) {
        self.score += types::BONUS_FRUIT_POINTS;
        events.ate_bonus = true;
        self.bonus_active = false;
        self.bonus_spawn_timer = (float)raylib::get_random_value(types::BONUS_MIN_DELAY_SEC, types::BONUS_MAX_DELAY_SEC);
        self.spawn_burst(self.bonus_fruit.x, self.bonus_fruit.y, 255, 210, 60, 22);
        self.spawn_popup(self.bonus_fruit.x, self.bonus_fruit.y, types::BONUS_FRUIT_POINTS, true);
    }
}
