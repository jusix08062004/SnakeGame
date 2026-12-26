const std = @import("std");
const rl = @import("../lib/raylib-zig/raylib.zig");
const t = @import("types.zig");
const w = @import("world.zig");

const SPRITE_SHEET_DATA = @import("../assets.zig").snake_body_png;

fn fmtZ(buf: []u8, comptime fmt: []const u8, args: anytype) [:0]const u8 {
    if (buf.len == 0) return "";
    const s = std.fmt.bufPrint(buf[0 .. buf.len - 1], fmt, args) catch return "";
    buf[s.len] = 0;
    return buf[0..s.len :0];
}

pub const Renderer = struct {
    canvas: rl.RenderTexture2D,
    menu_bg_tex: rl.RenderTexture2D,
    board_bg_tex: rl.RenderTexture2D,
    sprite_sheet: rl.Texture2D,

    head_source: rl.Rectangle,
    head_dead_source: rl.Rectangle,
    body_straight_source: rl.Rectangle,
    body_tail_source: rl.Rectangle,
    fruit_source: rl.Rectangle,
    body_corner_tl: rl.Rectangle,
    body_corner_tr: rl.Rectangle,
    body_corner_bl: rl.Rectangle,
    body_corner_br: rl.Rectangle,

    pub fn init() Renderer {
        const body_img = rl.loadImageFromMemory(".png", SPRITE_SHEET_DATA) catch unreachable;
        const sprite_sheet = rl.loadTextureFromImage(body_img) catch unreachable;
        rl.setTextureFilter(sprite_sheet, .bilinear);
        rl.unloadImage(body_img);

        const canvas = rl.loadRenderTexture(t.GAME_WIDTH, t.GAME_HEIGHT) catch unreachable;
        rl.setTextureFilter(canvas.texture, .bilinear);

        const menu_bg_tex = rl.loadRenderTexture(t.GAME_WIDTH, t.GAME_HEIGHT) catch unreachable;
        rl.beginTextureMode(menu_bg_tex);
        var y: i32 = 0;
        while (y < t.GAME_HEIGHT) : (y += 4) {
            const g: u8 = @intCast(18 + @divTrunc(y * 34, t.GAME_HEIGHT));
            rl.drawRectangle(0, y, t.GAME_WIDTH, 4, rl.Color.init(10, g, 18, 255));
        }
        rl.endTextureMode();

        const board_bg_tex = rl.loadRenderTexture(t.BOARD_SIZE, t.BOARD_SIZE) catch unreachable;
        rl.beginTextureMode(board_bg_tex);
        rl.clearBackground(rl.Color.init(38, 114, 56, 255));
        const light = rl.Color.init(46, 132, 66, 255);
        var row: i32 = 0;
        while (row < t.CELL_COUNT) : (row += 1) {
            var col: i32 = 0;
            while (col < t.CELL_COUNT) : (col += 1) {
                if (@mod(row + col, 2) != 0) {
                    rl.drawRectangle(col * t.CELL_SIZE, row * t.CELL_SIZE, t.CELL_SIZE, t.CELL_SIZE, light);
                }
            }
        }
        rl.endTextureMode();

        const stride = @as(f32, @floatFromInt(sprite_sheet.width)) / 3.0;
        const pad = stride * (8.0 / 144.0);
        const tile = stride - 2.0 * pad;
        const r_at = struct {
            fn call(s: f32, p: f32, tl: f32, cx: f32, cy: f32) rl.Rectangle {
                return rl.Rectangle.init(cx * s + p, cy * s + p, tl, tl);
            }
        }.call;

        return .{
            .canvas = canvas,
            .menu_bg_tex = menu_bg_tex,
            .board_bg_tex = board_bg_tex,
            .sprite_sheet = sprite_sheet,
            .head_source = r_at(stride, pad, tile, 0.0, 0.0),
            .body_corner_tl = r_at(stride, pad, tile, 1.0, 0.0),
            .body_corner_tr = r_at(stride, pad, tile, 2.0, 0.0),
            .head_dead_source = r_at(stride, pad, tile, 0.0, 1.0),
            .body_corner_bl = r_at(stride, pad, tile, 1.0, 1.0),
            .body_corner_br = r_at(stride, pad, tile, 2.0, 1.0),
            .fruit_source = r_at(stride, pad, tile, 0.0, 2.0),
            .body_tail_source = r_at(stride, pad, tile, 1.0, 2.0),
            .body_straight_source = r_at(stride, pad, tile, 2.0, 2.0),
        };
    }

    pub fn deinit(self: *Renderer) void {
        rl.unloadRenderTexture(self.menu_bg_tex);
        rl.unloadRenderTexture(self.board_bg_tex);
        rl.unloadRenderTexture(self.canvas);
        rl.unloadTexture(self.sprite_sheet);
    }

    pub fn draw(self: *Renderer, world: *const w.SnakeWorld, state: t.GameState, menu_mode: t.GameMode, high_score: i32, muted: bool) void {
        rl.beginTextureMode(self.canvas);
        rl.clearBackground(rl.Color.dark_gray);

        if (state == .menu) {
            self.drawMenu(menu_mode, high_score, muted, world.elapsed_time);
        } else {
            self.drawBoardAndWorld(world, state, high_score, muted);
            if (state == .paused or state == .gameover_screen or state == .victory_screen) {
                self.drawOverlay(state, world.score, high_score);
            }
        }

        rl.endTextureMode();

        rl.beginDrawing();
        rl.clearBackground(rl.Color.black);

        const sw: f32 = @floatFromInt(rl.getScreenWidth());
        const sh: f32 = @floatFromInt(rl.getScreenHeight());
        const gw: f32 = @floatFromInt(t.GAME_WIDTH);
        const gh: f32 = @floatFromInt(t.GAME_HEIGHT);
        const scale = @min(sw / gw, sh / gh);
        const dest_w = gw * scale;
        const dest_h = gh * scale;
        const offset_x = (sw - dest_w) * 0.5;
        const offset_y = (sh - dest_h) * 0.5;

        const src = rl.Rectangle.init(
            0.0,
            0.0,
            @floatFromInt(self.canvas.texture.width),
            -@as(f32, @floatFromInt(self.canvas.texture.height)),
        );
        const dest = rl.Rectangle.init(offset_x, offset_y, dest_w, dest_h);
        rl.drawTexturePro(self.canvas.texture, src, dest, rl.Vector2.init(0.0, 0.0), 0.0, rl.Color.white);

        rl.endDrawing();
    }

    fn drawMenu(self: *Renderer, menu_mode: t.GameMode, high_score: i32, muted: bool, time: f32) void {
        rl.drawTextureRec(
            self.menu_bg_tex.texture,
            rl.Rectangle.init(0.0, 0.0, @floatFromInt(t.GAME_WIDTH), -@as(f32, @floatFromInt(t.GAME_HEIGHT))),
            rl.Vector2.init(0.0, 0.0),
            rl.Color.white,
        );

        const bob = @sin(time * 2.5) * 4.0;
        const deco_dst = rl.Rectangle.init(@as(f32, @floatFromInt(t.BOARD_SIZE)) * 0.5 - 36.0, 95.0 + bob, 72.0, 72.0);
        rl.drawTexturePro(self.sprite_sheet, self.head_source, deco_dst, rl.Vector2.init(0.0, 0.0), 0.0, rl.Color.white);

        const title = "ZIG SNAKE GAME";
        rl.drawText(title, @divTrunc(t.BOARD_SIZE - rl.measureText(title, 38), 2), 190, 38, rl.Color.green);

        const start_prompt = "Press [ENTER] to Start";
        const pulse: u8 = @intFromFloat(190.0 + 65.0 * @sin(time * 4.0));
        rl.drawText(start_prompt, @divTrunc(t.BOARD_SIZE - rl.measureText(start_prompt, 22), 2), 265, 22, rl.Color.init(245, 245, 245, pulse));

        const mode_text: [:0]const u8 = if (menu_mode == .wrap) "[TAB] Mode: WRAP (No Walls)" else "[TAB] Mode: WALLS (Classic)";
        const mode_color = if (menu_mode == .wrap) rl.Color.sky_blue else rl.Color.orange;
        rl.drawText(mode_text, @divTrunc(t.BOARD_SIZE - rl.measureText(mode_text, 20), 2), 320, 20, mode_color);

        var hs_buf: [64]u8 = undefined;
        const hs_u: u32 = @intCast(@max(0, high_score));
        const hs_text = fmtZ(&hs_buf, "HIGH SCORE: {d:0>4}", .{hs_u});
        rl.drawText(hs_text, @divTrunc(t.BOARD_SIZE - rl.measureText(hs_text, 22), 2), 375, 22, rl.Color.gold);

        const author_text = "v1.2.0  |  by JusiX (@jusix08062004)";
        rl.drawText(author_text, @divTrunc(t.BOARD_SIZE - rl.measureText(author_text, 17), 2), 430, 17, rl.Color.init(135, 195, 150, 255));

        const controls = "WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute";
        rl.drawText(controls, @divTrunc(t.BOARD_SIZE - rl.measureText(controls, 16), 2), 540, 16, rl.Color.light_gray);

        var foot_buf: [96]u8 = undefined;
        const aud_str: []const u8 = if (muted) "MUTED" else "ON";
        const footer = fmtZ(&foot_buf, "[F11] Fullscreen   |   Audio: {s}   |   [ESC] Exit", .{aud_str});
        rl.drawText(footer, @divTrunc(t.BOARD_SIZE - rl.measureText(footer, 15), 2), 575, 15, rl.Color.gray);
    }

    fn drawBoardAndWorld(self: *Renderer, world: *const w.SnakeWorld, state: t.GameState, high_score: i32, muted: bool) void {
        var shake_x: f32 = 0.0;
        var shake_y: f32 = 0.0;
        if (world.shake_timer > 0.0) {
            const mag = (world.shake_timer / 0.28) * 6.0;
            shake_x = @sin(world.elapsed_time * 75.0) * mag;
            shake_y = @cos(world.elapsed_time * 63.0) * mag;
        }

        rl.drawTextureRec(
            self.board_bg_tex.texture,
            rl.Rectangle.init(0.0, 0.0, @floatFromInt(t.BOARD_SIZE), -@as(f32, @floatFromInt(t.BOARD_SIZE))),
            rl.Vector2.init(shake_x, shake_y),
            rl.Color.white,
        );

        if (world.mode == .walls) {
            rl.drawRectangleLinesEx(rl.Rectangle.init(shake_x, shake_y, @floatFromInt(t.BOARD_SIZE), @floatFromInt(t.BOARD_SIZE)), 4.0, rl.Color.init(220, 75, 55, 220));
        }

        const cell_f: f32 = @floatFromInt(t.CELL_SIZE);
        const fruit_pulse = 1.0 + 0.06 * @sin(world.elapsed_time * 5.0);
        const fruit_size = cell_f * fruit_pulse;
        const dest_fruit = rl.Rectangle.init(
            (@as(f32, @floatFromInt(world.fruit.x)) + 0.5) * cell_f + shake_x,
            (@as(f32, @floatFromInt(world.fruit.y)) + 0.5) * cell_f + shake_y,
            fruit_size,
            fruit_size,
        );
        rl.drawTexturePro(self.sprite_sheet, self.fruit_source, dest_fruit, rl.Vector2.init(fruit_size * 0.5, fruit_size * 0.5), 0.0, rl.Color.white);

        if (world.bonus_active) {
            const b_pulse = 1.05 + 0.10 * @sin(world.elapsed_time * 9.0);
            const b_size = cell_f * b_pulse;
            const alpha = if (world.bonus_timer < 2.0) (0.45 + 0.55 * @sin(world.bonus_timer * 14.0)) else 1.0;
            const cx = (@as(f32, @floatFromInt(world.bonus_fruit.x)) + 0.5) * cell_f + shake_x;
            const cy = (@as(f32, @floatFromInt(world.bonus_fruit.y)) + 0.5) * cell_f + shake_y;

            rl.drawCircle(@intFromFloat(cx), @intFromFloat(cy), cell_f * 0.55, rl.fade(rl.Color.gold, 0.28 * alpha));
            rl.drawTexturePro(self.sprite_sheet, self.fruit_source, rl.Rectangle.init(cx, cy, b_size, b_size), rl.Vector2.init(b_size * 0.5, b_size * 0.5), 0.0, rl.fade(rl.Color.gold, alpha));

            var ratio = world.bonus_timer / t.BONUS_LIFETIME_SEC;
            if (ratio < 0.0) ratio = 0.0;
            if (ratio > 1.0) ratio = 1.0;
            rl.drawRectangle(
                world.bonus_fruit.x * t.CELL_SIZE + 3 + @as(i32, @intFromFloat(shake_x)),
                world.bonus_fruit.y * t.CELL_SIZE + t.CELL_SIZE - 4 + @as(i32, @intFromFloat(shake_y)),
                @intFromFloat(@as(f32, @floatFromInt(t.CELL_SIZE - 6)) * ratio),
                3,
                rl.Color.gold,
            );
        }

        for (0..world.tail_len) |i| {
            const seg = world.tail[i];
            const dest_rec = rl.Rectangle.init(
                (@as(f32, @floatFromInt(seg.x)) + 0.5) * cell_f + shake_x,
                (@as(f32, @floatFromInt(seg.y)) + 0.5) * cell_f + shake_y,
                cell_f,
                cell_f,
            );
            const origin = rl.Vector2.init(cell_f * 0.5, cell_f * 0.5);

            const current_dir = seg.dir;
            const next_dir = if (i == world.tail_len - 1) current_dir else world.tail[i + 1].dir;
            var current_source = self.body_straight_source;
            var rotation: f32 = 0.0;

            if (i == world.tail_len - 1) {
                current_source = self.body_tail_source;
                rotation = switch (current_dir) {
                    .up => 0.0,
                    .down => 180.0,
                    .left => 270.0,
                    .right => 90.0,
                    .stop => 0.0,
                };
            } else if (current_dir == next_dir) {
                if (current_dir == .left or current_dir == .right) rotation = 90.0;
            } else {
                if ((next_dir == .up and current_dir == .right) or (next_dir == .left and current_dir == .down)) {
                    current_source = self.body_corner_tl;
                } else if ((next_dir == .up and current_dir == .left) or (next_dir == .right and current_dir == .down)) {
                    current_source = self.body_corner_tr;
                } else if ((next_dir == .down and current_dir == .right) or (next_dir == .left and current_dir == .up)) {
                    current_source = self.body_corner_bl;
                } else if ((next_dir == .down and current_dir == .left) or (next_dir == .right and current_dir == .up)) {
                    current_source = self.body_corner_br;
                }
            }

            rl.drawTexturePro(self.sprite_sheet, current_source, dest_rec, origin, rotation, rl.Color.white);
        }

        const head_angle: f32 = switch (world.head.dir) {
            .up => 0.0,
            .right => 90.0,
            .down => 180.0,
            .left => 270.0,
            .stop => 0.0,
        };
        const dest_head = rl.Rectangle.init(
            (@as(f32, @floatFromInt(world.head.x)) + 0.5) * cell_f + shake_x,
            (@as(f32, @floatFromInt(world.head.y)) + 0.5) * cell_f + shake_y,
            cell_f,
            cell_f,
        );
        const head_origin = rl.Vector2.init(cell_f * 0.5, cell_f * 0.5);
        const current_head_src = if (state == .gameover_screen) self.head_dead_source else self.head_source;
        rl.drawTexturePro(self.sprite_sheet, current_head_src, dest_head, head_origin, head_angle + 180.0, rl.Color.white);

        for (world.particles[0..world.particle_count]) |p| {
            var a = p.life / p.max_life;
            if (a < 0.0) a = 0.0;
            if (a > 1.0) a = 1.0;
            rl.drawCircle(@intFromFloat(p.x + shake_x), @intFromFloat(p.y + shake_y), p.radius * a, rl.Color.init(p.r, p.g, p.b, @intFromFloat(255.0 * a)));
        }

        for (world.popups[0..world.popup_count]) |ft| {
            var a = ft.life / ft.max_life;
            if (a < 0.0) a = 0.0;
            if (a > 1.0) a = 1.0;
            var col = if (ft.is_bonus) rl.Color.gold else rl.Color.ray_white;
            col.a = @intFromFloat(255.0 * a);
            var pop_buf: [24]u8 = undefined;
            const txt = fmtZ(&pop_buf, "+{d}", .{ft.points});
            const tw = rl.measureText(txt, 18);
            rl.drawText(txt, @intFromFloat(ft.x - @as(f32, @floatFromInt(tw)) * 0.5 + shake_x), @intFromFloat(ft.y + shake_y), 18, col);
        }

        rl.drawRectangle(0, t.BOARD_SIZE, t.GAME_WIDTH, t.HUD_HEIGHT, rl.Color.init(14, 18, 22, 255));
        rl.drawLine(0, t.BOARD_SIZE, t.GAME_WIDTH, t.BOARD_SIZE, rl.Color.init(45, 70, 55, 255));

        var b1: [32]u8 = undefined;
        var b2: [32]u8 = undefined;
        var b3: [32]u8 = undefined;
        const sc_u: u32 = @intCast(@max(0, world.score));
        const best_u: u32 = @intCast(@max(0, high_score));
        rl.drawText(fmtZ(&b1, "SCORE: {d:0>4}", .{sc_u}), 14, t.BOARD_SIZE + 10, 20, rl.Color.ray_white);
        rl.drawText(fmtZ(&b2, "SPD: {d}%", .{@as(u32, @intCast(@max(0, @as(i32, @intFromFloat(world.speedPercent())))))}), 170, t.BOARD_SIZE + 10, 20, rl.Color.green);
        rl.drawText(fmtZ(&b3, "BEST: {d:0>4}", .{best_u}), 290, t.BOARD_SIZE + 10, 20, rl.Color.gold);

        const mode_badge: [:0]const u8 = if (world.mode == .wrap) "WRAP" else "WALL";
        rl.drawText(mode_badge, 445, t.BOARD_SIZE + 11, 18, if (world.mode == .wrap) rl.Color.sky_blue else rl.Color.orange);
        rl.drawText(if (muted) "[MUTE]" else "[SND]", 512, t.BOARD_SIZE + 11, 18, if (muted) rl.Color.red else rl.Color.light_gray);
    }

    fn drawOverlay(_: *Renderer, state: t.GameState, score: i32, high_score: i32) void {
        rl.drawRectangle(0, 0, t.BOARD_SIZE, t.BOARD_SIZE, rl.fade(rl.Color.black, 0.65));

        if (state == .paused) {
            const title = "PAUSED";
            rl.drawText(title, @divTrunc(t.BOARD_SIZE - rl.measureText(title, 38), 2), @divTrunc(t.BOARD_SIZE, 2) - 50, 38, rl.Color.ray_white);
            const sub1 = "[ENTER / P / SPACE] Resume";
            rl.drawText(sub1, @divTrunc(t.BOARD_SIZE - rl.measureText(sub1, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 10, 20, rl.Color.light_gray);
            const sub2 = "[M] Main Menu";
            rl.drawText(sub2, @divTrunc(t.BOARD_SIZE - rl.measureText(sub2, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 42, 20, rl.Color.gray);
            return;
        }

        const is_win = state == .victory_screen;
        const end_title: [:0]const u8 = if (is_win) "YOU WIN!" else "GAME OVER";
        rl.drawText(end_title, @divTrunc(t.BOARD_SIZE - rl.measureText(end_title, 40), 2), @divTrunc(t.BOARD_SIZE, 2) - 65, 40, if (is_win) rl.Color.gold else rl.Color.red);

        var sc_buf: [64]u8 = undefined;
        const sc_text = fmtZ(&sc_buf, "SCORE: {d}   |   BEST: {d}", .{ score, high_score });
        rl.drawText(sc_text, @divTrunc(t.BOARD_SIZE - rl.measureText(sc_text, 22), 2), @divTrunc(t.BOARD_SIZE, 2) - 10, 22, rl.Color.ray_white);

        const p1 = "[ENTER] Play Again";
        rl.drawText(p1, @divTrunc(t.BOARD_SIZE - rl.measureText(p1, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 35, 20, rl.Color.green);
        const p2 = "[M / ESC] Main Menu";
        rl.drawText(p2, @divTrunc(t.BOARD_SIZE - rl.measureText(p2, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 68, 20, rl.Color.light_gray);
    }
};
