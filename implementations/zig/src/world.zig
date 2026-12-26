const rl = @import("../lib/raylib-zig/raylib.zig");
const t = @import("types.zig");

const MAX_PARTICLES: usize = 128;
const MAX_POPUPS: usize = 16;

fn isOpposite(a: t.Direction, b: t.Direction) bool {
    return (a == .left and b == .right) or
        (a == .right and b == .left) or
        (a == .up and b == .down) or
        (a == .down and b == .up);
}

pub const SnakeWorld = struct {
    mode: t.GameMode = .wrap,
    head: t.SnakeSegment = .{},
    tail: [t.MAX_CELLS]t.SnakeSegment = undefined,
    tail_len: usize = 0,

    fruit: t.FoodPoint = .{},
    bonus_fruit: t.FoodPoint = .{},
    bonus_active: bool = false,
    bonus_timer: f32 = 0.0,
    bonus_spawn_timer: f32 = 0.0,

    dir: t.Direction = .stop,
    input_queue: [2]t.Direction = .{ .stop, .stop },
    input_count: usize = 0,

    score: i32 = 0,
    game_over: bool = false,
    victory: bool = false,
    move_timer: f32 = 0.0,
    shake_timer: f32 = 0.0,
    elapsed_time: f32 = 0.0,

    particles: [MAX_PARTICLES]t.Particle = undefined,
    particle_count: usize = 0,
    popups: [MAX_POPUPS]t.FloatingText = undefined,
    popup_count: usize = 0,

    pub fn init() SnakeWorld {
        var w = SnakeWorld{};
        w.reset(.wrap);
        return w;
    }

    pub fn reset(self: *SnakeWorld, mode: t.GameMode) void {
        self.mode = mode;
        self.game_over = false;
        self.victory = false;
        self.dir = .stop;
        self.input_count = 0;
        self.score = 0;
        self.move_timer = 0.0;
        self.shake_timer = 0.0;
        self.elapsed_time = 0.0;

        self.head = .{ .x = @divTrunc(t.CELL_COUNT, 2), .y = @divTrunc(t.CELL_COUNT, 2), .dir = .stop };
        self.tail[0] = .{ .x = self.head.x, .y = self.head.y + 1, .dir = .up };
        self.tail_len = 1;

        self.bonus_active = false;
        self.bonus_timer = 0.0;
        self.bonus_spawn_timer = @floatFromInt(rl.getRandomValue(t.BONUS_MIN_DELAY_SEC, t.BONUS_MAX_DELAY_SEC));

        self.particle_count = 0;
        self.popup_count = 0;

        if (!self.spawnOnFreeCell(&self.fruit, false)) {
            self.victory = true;
        }
    }

    pub fn queueDirection(self: *SnakeWorld, next: t.Direction) void {
        if (next == .stop or self.game_over or self.victory) return;
        if (self.input_count >= 2) return;

        const ref_dir = if (self.input_count > 0) self.input_queue[self.input_count - 1] else self.dir;
        if (ref_dir == .stop and next == .down) return;
        if (next == ref_dir or isOpposite(next, ref_dir)) return;

        self.input_queue[self.input_count] = next;
        self.input_count += 1;
    }

    pub fn moveInterval(self: *const SnakeWorld) f32 {
        const val = t.BASE_MOVE_INTERVAL - @as(f32, @floatFromInt(self.score)) * t.SPEED_STEP_PER_POINT;
        return if (val < t.MIN_MOVE_INTERVAL) t.MIN_MOVE_INTERVAL else val;
    }

    pub fn speedPercent(self: *const SnakeWorld) f32 {
        const denom = t.BASE_MOVE_INTERVAL - t.MIN_MOVE_INTERVAL;
        var ratio = 1.0 - (self.moveInterval() - t.MIN_MOVE_INTERVAL) / denom;
        if (ratio < 0.0) ratio = 0.0;
        if (ratio > 1.0) ratio = 1.0;
        return ratio * 100.0;
    }

    fn spawnOnFreeCell(self: *const SnakeWorld, out_point: *t.FoodPoint, exclude_fruit: bool) bool {
        var free_cells: [t.MAX_CELLS]t.FoodPoint = undefined;
        var free_count: usize = 0;

        var y: i32 = 0;
        while (y < t.CELL_COUNT) : (y += 1) {
            var x: i32 = 0;
            while (x < t.CELL_COUNT) : (x += 1) {
                if (self.head.x == x and self.head.y == y) continue;
                if (exclude_fruit and self.fruit.x == x and self.fruit.y == y) continue;

                var occupied = false;
                for (self.tail[0..self.tail_len]) |seg| {
                    if (seg.x == x and seg.y == y) {
                        occupied = true;
                        break;
                    }
                }
                if (!occupied) {
                    free_cells[free_count] = .{ .x = x, .y = y };
                    free_count += 1;
                }
            }
        }

        if (free_count == 0) return false;
        const idx: usize = @intCast(rl.getRandomValue(0, @intCast(free_count - 1)));
        out_point.* = free_cells[idx];
        return true;
    }

    fn spawnBurst(self: *SnakeWorld, cell_x: i32, cell_y: i32, r: u8, g: u8, b: u8, count: usize) void {
        const cx = (@as(f32, @floatFromInt(cell_x)) + 0.5) * @as(f32, @floatFromInt(t.CELL_SIZE));
        const cy = (@as(f32, @floatFromInt(cell_y)) + 0.5) * @as(f32, @floatFromInt(t.CELL_SIZE));

        var i: usize = 0;
        while (i < count) : (i += 1) {
            if (self.particle_count >= MAX_PARTICLES) break;
            const ang = @as(f32, @floatFromInt(rl.getRandomValue(0, 6283))) / 1000.0;
            const spd: f32 = @floatFromInt(rl.getRandomValue(45, 145));
            const life = @as(f32, @floatFromInt(rl.getRandomValue(28, 52))) / 100.0;
            const rad = @as(f32, @floatFromInt(rl.getRandomValue(22, 45))) / 10.0;
            self.particles[self.particle_count] = .{
                .x = cx,
                .y = cy,
                .vx = @cos(ang) * spd,
                .vy = @sin(ang) * spd,
                .life = life,
                .max_life = life,
                .radius = rad,
                .r = r,
                .g = g,
                .b = b,
            };
            self.particle_count += 1;
        }
    }

    fn spawnPopup(self: *SnakeWorld, cell_x: i32, cell_y: i32, points: i32, is_bonus: bool) void {
        if (self.popup_count >= MAX_POPUPS) return;
        self.popups[self.popup_count] = .{
            .x = (@as(f32, @floatFromInt(cell_x)) + 0.5) * @as(f32, @floatFromInt(t.CELL_SIZE)),
            .y = @floatFromInt(cell_y * t.CELL_SIZE),
            .life = 0.75,
            .max_life = 0.75,
            .points = points,
            .is_bonus = is_bonus,
        };
        self.popup_count += 1;
    }

    pub fn update(self: *SnakeWorld, dt: f32, events: *t.StepEvents) void {
        events.* = .{};
        self.elapsed_time += dt;

        if (self.shake_timer > 0.0) {
            self.shake_timer -= dt;
            if (self.shake_timer < 0.0) self.shake_timer = 0.0;
        }

        var pi: usize = self.particle_count;
        while (pi > 0) {
            pi -= 1;
            self.particles[pi].x += self.particles[pi].vx * dt;
            self.particles[pi].y += self.particles[pi].vy * dt;
            self.particles[pi].vx *= 0.94;
            self.particles[pi].vy *= 0.94;
            self.particles[pi].life -= dt;
            if (self.particles[pi].life <= 0.0) {
                self.particles[pi] = self.particles[self.particle_count - 1];
                self.particle_count -= 1;
            }
        }

        var fi: usize = self.popup_count;
        while (fi > 0) {
            fi -= 1;
            self.popups[fi].y -= 28.0 * dt;
            self.popups[fi].life -= dt;
            if (self.popups[fi].life <= 0.0) {
                self.popups[fi] = self.popups[self.popup_count - 1];
                self.popup_count -= 1;
            }
        }

        if (self.game_over or self.victory) return;
        if (self.dir == .stop and self.input_count == 0) return;

        if (self.dir != .stop) {
            if (!self.bonus_active) {
                self.bonus_spawn_timer -= dt;
                if (self.bonus_spawn_timer <= 0.0) {
                    if (self.spawnOnFreeCell(&self.bonus_fruit, true)) {
                        self.bonus_active = true;
                        self.bonus_timer = t.BONUS_LIFETIME_SEC;
                    } else {
                        self.bonus_spawn_timer = @floatFromInt(rl.getRandomValue(t.BONUS_MIN_DELAY_SEC, t.BONUS_MAX_DELAY_SEC));
                    }
                }
            } else {
                self.bonus_timer -= dt;
                if (self.bonus_timer <= 0.0) {
                    self.bonus_active = false;
                    self.bonus_spawn_timer = @floatFromInt(rl.getRandomValue(t.BONUS_MIN_DELAY_SEC, t.BONUS_MAX_DELAY_SEC));
                }
            }
        }

        self.move_timer += dt;
        if (self.dir != .stop and self.move_timer < self.moveInterval()) return;
        self.move_timer = 0.0;

        if (self.input_count > 0) {
            self.dir = self.input_queue[0];
            if (self.input_count > 1) {
                self.input_queue[0] = self.input_queue[1];
            }
            self.input_count -= 1;
        }
        if (self.dir == .stop) return;

        var next_x = self.head.x;
        var next_y = self.head.y;
        switch (self.dir) {
            .left => next_x -= 1,
            .right => next_x += 1,
            .up => next_y -= 1,
            .down => next_y += 1,
            .stop => {},
        }

        if (self.mode == .wrap) {
            if (next_x < 0) next_x = t.CELL_COUNT - 1 else if (next_x >= t.CELL_COUNT) next_x = 0;
            if (next_y < 0) next_y = t.CELL_COUNT - 1 else if (next_y >= t.CELL_COUNT) next_y = 0;
        } else {
            if (next_x < 0 or next_x >= t.CELL_COUNT or next_y < 0 or next_y >= t.CELL_COUNT) {
                self.game_over = true;
                self.shake_timer = 0.28;
                events.crashed = true;
                self.spawnBurst(self.head.x, self.head.y, 235, 70, 70, 18);
                return;
            }
        }

        const ate_fruit = (next_x == self.fruit.x and next_y == self.fruit.y);
        const ate_bonus = (self.bonus_active and next_x == self.bonus_fruit.x and next_y == self.bonus_fruit.y);
        const growing = ate_fruit or ate_bonus;

        self.head.dir = self.dir;
        const prev_tail_end = if (self.tail_len > 0) self.tail[self.tail_len - 1] else self.head;
        var carry = self.head;
        for (0..self.tail_len) |i| {
            const tmp = self.tail[i];
            self.tail[i] = carry;
            carry = tmp;
        }
        if (growing and self.tail_len < t.MAX_CELLS) {
            self.tail[self.tail_len] = prev_tail_end;
            self.tail_len += 1;
        }

        self.head.x = next_x;
        self.head.y = next_y;

        for (self.tail[0..self.tail_len]) |seg| {
            if (seg.x == self.head.x and seg.y == self.head.y) {
                self.game_over = true;
                self.shake_timer = 0.28;
                events.crashed = true;
                self.spawnBurst(self.head.x, self.head.y, 235, 70, 70, 18);
                return;
            }
        }

        if (ate_fruit) {
            self.score += t.REGULAR_FRUIT_POINTS;
            events.ate_fruit = true;
            self.spawnBurst(self.fruit.x, self.fruit.y, 230, 55, 65, 14);
            self.spawnPopup(self.fruit.x, self.fruit.y, t.REGULAR_FRUIT_POINTS, false);
            if (!self.spawnOnFreeCell(&self.fruit, self.bonus_active)) {
                self.victory = true;
                events.won = true;
                return;
            }
        }

        if (ate_bonus) {
            self.score += t.BONUS_FRUIT_POINTS;
            events.ate_bonus = true;
            self.bonus_active = false;
            self.bonus_spawn_timer = @floatFromInt(rl.getRandomValue(t.BONUS_MIN_DELAY_SEC, t.BONUS_MAX_DELAY_SEC));
            self.spawnBurst(self.bonus_fruit.x, self.bonus_fruit.y, 255, 210, 60, 22);
            self.spawnPopup(self.bonus_fruit.x, self.bonus_fruit.y, t.BONUS_FRUIT_POINTS, true);
        }
    }
};
