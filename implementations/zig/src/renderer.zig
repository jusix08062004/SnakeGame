const std = @import("std");
const rl = @import("raylib.zig");
const t = @import("types.zig");
const w = @import("world.zig");

const SPRITE_SHEET_DATA = @import("../assets.zig").snake_body_png;

fn fmtZ(buf: []u8, comptime fmt: []const u8, args: anytype) [*:0]const u8 {
    if (buf.len == 0) return "";
    const s = std.fmt.bufPrint(buf[0 .. buf.len - 1], fmt, args) catch return "";
    buf[s.len] = 0;
    return @ptrCast(buf.ptr);
}

pub const Renderer = struct {
    canvas: rl.RenderTexture2D = .{},
    menu_bg_tex: rl.RenderTexture2D = .{},
    board_bg_tex: rl.RenderTexture2D = .{},
    sprite_sheet: rl.Texture2D = .{},

    head_source: rl.Rectangle = .{},
    head_dead_source: rl.Rectangle = .{},
    body_straight_source: rl.Rectangle = .{},
    body_tail_source: rl.Rectangle = .{},
    fruit_source: rl.Rectangle = .{},
    body_corner_tl: rl.Rectangle = .{},
    body_corner_tr: rl.Rectangle = .{},
    body_corner_bl: rl.Rectangle = .{},
    body_corner_br: rl.Rectangle = .{},

    pub fn init() Renderer {
        var r = Renderer{};
        const body_img = rl.LoadImageFromMemory(".png", SPRITE_SHEET_DATA.ptr, @intCast(SPRITE_SHEET_DATA.len));
        r.sprite_sheet = rl.LoadTextureFromImage(body_img);
        rl.SetTextureFilter(r.sprite_sheet, rl.TEXTURE_FILTER_BILINEAR);
        rl.UnloadImage(body_img);

        r.canvas = rl.LoadRenderTexture(t.GAME_WIDTH, t.GAME_HEIGHT);
        rl.SetTextureFilter(r.canvas.texture, rl.TEXTURE_FILTER_BILINEAR);

        r.menu_bg_tex = rl.LoadRenderTexture(t.GAME_WIDTH, t.GAME_HEIGHT);
        rl.BeginTextureMode(r.menu_bg_tex);
        var y: i32 = 0;
        while (y < t.GAME_HEIGHT) : (y += 4) {
            const g: u8 = @intCast(18 + @divTrunc(y * 34, t.GAME_HEIGHT));
            rl.DrawRectangle(0, y, t.GAME_WIDTH, 4, .{ .r = 10, .g = g, .b = 18, .a = 255 });
        }
        rl.EndTextureMode();

        r.board_bg_tex = rl.LoadRenderTexture(t.BOARD_SIZE, t.BOARD_SIZE);
        rl.BeginTextureMode(r.board_bg_tex);
        rl.ClearBackground(.{ .r = 38, .g = 114, .b = 56, .a = 255 });
        const light = rl.Color{ .r = 46, .g = 132, .b = 66, .a = 255 };
        var row: i32 = 0;
        while (row < t.CELL_COUNT) : (row += 1) {
            var col: i32 = 0;
            while (col < t.CELL_COUNT) : (col += 1) {
                if (@mod(row + col, 2) != 0) {
                    rl.DrawRectangle(col * t.CELL_SIZE, row * t.CELL_SIZE, t.CELL_SIZE, t.CELL_SIZE, light);
                }
            }
        }
        rl.EndTextureMode();

        const stride = @as(f32, @floatFromInt(r.sprite_sheet.width)) / 3.0;
        const pad = stride * (8.0 / 144.0);
        const tile = stride - 2.0 * pad;
        r.head_source          = .{ .x = 0.0 * stride + pad, .y = 0.0 * stride + pad, .width = tile, .height = tile };
        r.body_corner_tl       = .{ .x = 1.0 * stride + pad, .y = 0.0 * stride + pad, .width = tile, .height = tile };
        r.body_corner_tr       = .{ .x = 2.0 * stride + pad, .y = 0.0 * stride + pad, .width = tile, .height = tile };
        r.head_dead_source     = .{ .x = 0.0 * stride + pad, .y = 1.0 * stride + pad, .width = tile, .height = tile };
        r.body_corner_bl       = .{ .x = 1.0 * stride + pad, .y = 1.0 * stride + pad, .width = tile, .height = tile };
        r.body_corner_br       = .{ .x = 2.0 * stride + pad, .y = 1.0 * stride + pad, .width = tile, .height = tile };
        r.fruit_source         = .{ .x = 0.0 * stride + pad, .y = 2.0 * stride + pad, .width = tile, .height = tile };
        r.body_tail_source     = .{ .x = 1.0 * stride + pad, .y = 2.0 * stride + pad, .width = tile, .height = tile };
        r.body_straight_source = .{ .x = 2.0 * stride + pad, .y = 2.0 * stride + pad, .width = tile, .height = tile };

        return r;
    }

    pub fn deinit(self: *Renderer) void {
        rl.UnloadRenderTexture(self.menu_bg_tex);
        rl.UnloadRenderTexture(self.board_bg_tex);
        rl.UnloadRenderTexture(self.canvas);
        rl.UnloadTexture(self.sprite_sheet);
    }

    pub fn draw(self: *Renderer, world: *const w.SnakeWorld, state: t.GameState, menu_mode: t.GameMode, high_score: i32, muted: bool) void {
        rl.BeginTextureMode(self.canvas);
        rl.ClearBackground(rl.DARKGRAY);

        if (state == .menu) {
            self.drawMenu(menu_mode, high_score, muted, world.elapsed_time);
        } else {
            self.drawBoardAndWorld(world, state, high_score, muted);
            if (state == .paused or state == .gameover_screen or state == .victory_screen) {
                self.drawOverlay(state, world.score, high_score);
            }
        }

        rl.EndTextureMode();

        rl.BeginDrawing();
        rl.ClearBackground(rl.BLACK);

        const sw: f32 = @floatFromInt(rl.GetScreenWidth());
        const sh: f32 = @floatFromInt(rl.GetScreenHeight());
        const gw: f32 = @floatFromInt(t.GAME_WIDTH);
        const gh: f32 = @floatFromInt(t.GAME_HEIGHT);
        const scale = @min(sw / gw, sh / gh);
        const dest_w = gw * scale;
        const dest_h = gh * scale;
        const offset_x = (sw - dest_w) * 0.5;
        const offset_y = (sh - dest_h) * 0.5;

        const src = rl.Rectangle{
            .x = 0.0,
            .y = 0.0,
            .width = @floatFromInt(self.canvas.texture.width),
            .height = -@as(f32, @floatFromInt(self.canvas.texture.height)),
        };
        const dest = rl.Rectangle{ .x = offset_x, .y = offset_y, .width = dest_w, .height = dest_h };
        rl.DrawTexturePro(self.canvas.texture, src, dest, .{ .x = 0.0, .y = 0.0 }, 0.0, rl.WHITE);

        rl.EndDrawing();
    }

    fn drawMenu(self: *Renderer, menu_mode: t.GameMode, high_score: i32, muted: bool, time: f32) void {
        rl.DrawTextureRec(
            self.menu_bg_tex.texture,
            .{ .x = 0.0, .y = 0.0, .width = @floatFromInt(t.GAME_WIDTH), .height = -@as(f32, @floatFromInt(t.GAME_HEIGHT)) },
            .{ .x = 0.0, .y = 0.0 },
            rl.WHITE,
        );

        const bob = @sin(time * 2.5) * 4.0;
        const deco_dst = rl.Rectangle{ .x = @as(f32, @floatFromInt(t.BOARD_SIZE)) * 0.5 - 36.0, .y = 95.0 + bob, .width = 72.0, .height = 72.0 };
        rl.DrawTexturePro(self.sprite_sheet, self.head_source, deco_dst, .{ .x = 0.0, .y = 0.0 }, 0.0, rl.WHITE);

        const title = "ZIG SNAKE GAME";
        rl.DrawText(title, @divTrunc(t.BOARD_SIZE - rl.MeasureText(title, 38), 2), 190, 38, rl.GREEN);

        const start_prompt = "Press [ENTER] to Start";
        const pulse: u8 = @intFromFloat(190.0 + 65.0 * @sin(time * 4.0));
        rl.DrawText(start_prompt, @divTrunc(t.BOARD_SIZE - rl.MeasureText(start_prompt, 22), 2), 265, 22, .{ .r = 245, .g = 245, .b = 245, .a = pulse });

        const mode_text: [*:0]const u8 = if (menu_mode == .wrap) "[TAB] Mode: WRAP (No Walls)" else "[TAB] Mode: WALLS (Classic)";
        const mode_color = if (menu_mode == .wrap) rl.SKYBLUE else rl.ORANGE;
        rl.DrawText(mode_text, @divTrunc(t.BOARD_SIZE - rl.MeasureText(mode_text, 20), 2), 320, 20, mode_color);

        var hs_buf: [64]u8 = undefined;
        const hs_u: u32 = @intCast(@max(0, high_score));
        const hs_text = fmtZ(&hs_buf, "HIGH SCORE: {d:0>4}", .{hs_u});
        rl.DrawText(hs_text, @divTrunc(t.BOARD_SIZE - rl.MeasureText(hs_text, 22), 2), 375, 22, rl.GOLD);

        const author_text = "v1.0  |  by JusiX (@jusix08062004)";
        rl.DrawText(author_text, @divTrunc(t.BOARD_SIZE - rl.MeasureText(author_text, 17), 2), 430, 17, .{ .r = 135, .g = 195, .b = 150, .a = 255 });

        const controls = "WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute";
        rl.DrawText(controls, @divTrunc(t.BOARD_SIZE - rl.MeasureText(controls, 16), 2), 540, 16, rl.LIGHTGRAY);

        var foot_buf: [96]u8 = undefined;
        const aud_str: []const u8 = if (muted) "MUTED" else "ON";
        const footer = fmtZ(&foot_buf, "[F11] Fullscreen   |   Audio: {s}   |   [ESC] Exit", .{aud_str});
        rl.DrawText(footer, @divTrunc(t.BOARD_SIZE - rl.MeasureText(footer, 15), 2), 575, 15, rl.GRAY);
    }

    fn drawBoardAndWorld(self: *Renderer, world: *const w.SnakeWorld, state: t.GameState, high_score: i32, muted: bool) void {
        var shake_x: f32 = 0.0;
        var shake_y: f32 = 0.0;
        if (world.shake_timer > 0.0) {
            const mag = (world.shake_timer / 0.28) * 6.0;
            shake_x = @sin(world.elapsed_time * 75.0) * mag;
            shake_y = @cos(world.elapsed_time * 63.0) * mag;
        }

        rl.DrawTextureRec(
            self.board_bg_tex.texture,
            .{ .x = 0.0, .y = 0.0, .width = @floatFromInt(t.BOARD_SIZE), .height = -@as(f32, @floatFromInt(t.BOARD_SIZE)) },
            .{ .x = shake_x, .y = shake_y },
            rl.WHITE,
        );

        if (world.mode == .walls) {
            rl.DrawRectangleLinesEx(.{ .x = shake_x, .y = shake_y, .width = @floatFromInt(t.BOARD_SIZE), .height = @floatFromInt(t.BOARD_SIZE) }, 4.0, .{ .r = 220, .g = 75, .b = 55, .a = 220 });
        }

        const cell_f: f32 = @floatFromInt(t.CELL_SIZE);
        const fruit_pulse = 1.0 + 0.06 * @sin(world.elapsed_time * 5.0);
        const fruit_size = cell_f * fruit_pulse;
        const dest_fruit = rl.Rectangle{
            .x = (@as(f32, @floatFromInt(world.fruit.x)) + 0.5) * cell_f + shake_x,
            .y = (@as(f32, @floatFromInt(world.fruit.y)) + 0.5) * cell_f + shake_y,
            .width = fruit_size,
            .height = fruit_size,
        };
        rl.DrawTexturePro(self.sprite_sheet, self.fruit_source, dest_fruit, .{ .x = fruit_size * 0.5, .y = fruit_size * 0.5 }, 0.0, rl.WHITE);

        if (world.bonus_active) {
            const b_pulse = 1.05 + 0.10 * @sin(world.elapsed_time * 9.0);
            const b_size = cell_f * b_pulse;
            const alpha = if (world.bonus_timer < 2.0) (0.45 + 0.55 * @sin(world.bonus_timer * 14.0)) else 1.0;
            const cx = (@as(f32, @floatFromInt(world.bonus_fruit.x)) + 0.5) * cell_f + shake_x;
            const cy = (@as(f32, @floatFromInt(world.bonus_fruit.y)) + 0.5) * cell_f + shake_y;

            rl.DrawCircle(@intFromFloat(cx), @intFromFloat(cy), cell_f * 0.55, rl.Fade(rl.GOLD, 0.28 * alpha));
            rl.DrawTexturePro(self.sprite_sheet, self.fruit_source, .{ .x = cx, .y = cy, .width = b_size, .height = b_size }, .{ .x = b_size * 0.5, .y = b_size * 0.5 }, 0.0, rl.Fade(rl.GOLD, alpha));

            var ratio = world.bonus_timer / t.BONUS_LIFETIME_SEC;
            if (ratio < 0.0) ratio = 0.0;
            if (ratio > 1.0) ratio = 1.0;
            rl.DrawRectangle(
                world.bonus_fruit.x * t.CELL_SIZE + 3 + @as(i32, @intFromFloat(shake_x)),
                world.bonus_fruit.y * t.CELL_SIZE + t.CELL_SIZE - 4 + @as(i32, @intFromFloat(shake_y)),
                @intFromFloat(@as(f32, @floatFromInt(t.CELL_SIZE - 6)) * ratio),
                3,
                rl.GOLD,
            );
        }

        for (0..world.tail_len) |i| {
            const seg = world.tail[i];
            const dest_rec = rl.Rectangle{
                .x = (@as(f32, @floatFromInt(seg.x)) + 0.5) * cell_f + shake_x,
                .y = (@as(f32, @floatFromInt(seg.y)) + 0.5) * cell_f + shake_y,
                .width = cell_f,
                .height = cell_f,
            };
            const origin = rl.Vector2{ .x = cell_f * 0.5, .y = cell_f * 0.5 };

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

            rl.DrawTexturePro(self.sprite_sheet, current_source, dest_rec, origin, rotation, rl.WHITE);
        }

        const head_angle: f32 = switch (world.head.dir) {
            .up => 0.0,
            .right => 90.0,
            .down => 180.0,
            .left => 270.0,
            .stop => 0.0,
        };
        const dest_head = rl.Rectangle{
            .x = (@as(f32, @floatFromInt(world.head.x)) + 0.5) * cell_f + shake_x,
            .y = (@as(f32, @floatFromInt(world.head.y)) + 0.5) * cell_f + shake_y,
            .width = cell_f,
            .height = cell_f,
        };
        const head_origin = rl.Vector2{ .x = cell_f * 0.5, .y = cell_f * 0.5 };
        const current_head_src = if (state == .gameover_screen) self.head_dead_source else self.head_source;
        rl.DrawTexturePro(self.sprite_sheet, current_head_src, dest_head, head_origin, head_angle + 180.0, rl.WHITE);

        for (world.particles[0..world.particle_count]) |p| {
            var a = p.life / p.max_life;
            if (a < 0.0) a = 0.0;
            if (a > 1.0) a = 1.0;
            rl.DrawCircle(@intFromFloat(p.x + shake_x), @intFromFloat(p.y + shake_y), p.radius * a, .{
                .r = p.r,
                .g = p.g,
                .b = p.b,
                .a = @intFromFloat(255.0 * a),
            });
        }

        for (world.popups[0..world.popup_count]) |ft| {
            var a = ft.life / ft.max_life;
            if (a < 0.0) a = 0.0;
            if (a > 1.0) a = 1.0;
            var col = if (ft.is_bonus) rl.GOLD else rl.RAYWHITE;
            col.a = @intFromFloat(255.0 * a);
            var pop_buf: [24]u8 = undefined;
            const txt = fmtZ(&pop_buf, "+{d}", .{ft.points});
            const tw = rl.MeasureText(txt, 18);
            rl.DrawText(txt, @intFromFloat(ft.x - @as(f32, @floatFromInt(tw)) * 0.5 + shake_x), @intFromFloat(ft.y + shake_y), 18, col);
        }

        rl.DrawRectangle(0, t.BOARD_SIZE, t.GAME_WIDTH, t.HUD_HEIGHT, .{ .r = 14, .g = 18, .b = 22, .a = 255 });
        rl.DrawLine(0, t.BOARD_SIZE, t.GAME_WIDTH, t.BOARD_SIZE, .{ .r = 45, .g = 70, .b = 55, .a = 255 });

        var b1: [32]u8 = undefined;
        var b2: [32]u8 = undefined;
        var b3: [32]u8 = undefined;
        const sc_u: u32 = @intCast(@max(0, world.score));
        const best_u: u32 = @intCast(@max(0, high_score));
        rl.DrawText(fmtZ(&b1, "SCORE: {d:0>4}", .{sc_u}), 14, t.BOARD_SIZE + 10, 20, rl.RAYWHITE);
        rl.DrawText(fmtZ(&b2, "SPD: {d}%", .{@as(u32, @intCast(@max(0, @as(i32, @intFromFloat(world.speedPercent())))))}), 170, t.BOARD_SIZE + 10, 20, rl.GREEN);
        rl.DrawText(fmtZ(&b3, "BEST: {d:0>4}", .{best_u}), 290, t.BOARD_SIZE + 10, 20, rl.GOLD);

        const mode_badge: [*:0]const u8 = if (world.mode == .wrap) "WRAP" else "WALL";
        rl.DrawText(mode_badge, 445, t.BOARD_SIZE + 11, 18, if (world.mode == .wrap) rl.SKYBLUE else rl.ORANGE);
        rl.DrawText(if (muted) "[MUTE]" else "[SND]", 512, t.BOARD_SIZE + 11, 18, if (muted) rl.RED else rl.LIGHTGRAY);
    }

    fn drawOverlay(_: *Renderer, state: t.GameState, score: i32, high_score: i32) void {
        rl.DrawRectangle(0, 0, t.BOARD_SIZE, t.BOARD_SIZE, rl.Fade(rl.BLACK, 0.65));

        if (state == .paused) {
            const title = "PAUSED";
            rl.DrawText(title, @divTrunc(t.BOARD_SIZE - rl.MeasureText(title, 38), 2), @divTrunc(t.BOARD_SIZE, 2) - 50, 38, rl.RAYWHITE);
            const sub1 = "[ENTER / P / SPACE] Resume";
            rl.DrawText(sub1, @divTrunc(t.BOARD_SIZE - rl.MeasureText(sub1, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 10, 20, rl.LIGHTGRAY);
            const sub2 = "[M] Main Menu";
            rl.DrawText(sub2, @divTrunc(t.BOARD_SIZE - rl.MeasureText(sub2, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 42, 20, rl.GRAY);
            return;
        }

        const is_win = state == .victory_screen;
        const end_title: [*:0]const u8 = if (is_win) "YOU WIN!" else "GAME OVER";
        rl.DrawText(end_title, @divTrunc(t.BOARD_SIZE - rl.MeasureText(end_title, 40), 2), @divTrunc(t.BOARD_SIZE, 2) - 65, 40, if (is_win) rl.GOLD else rl.RED);

        var sc_buf: [64]u8 = undefined;
        const sc_text = fmtZ(&sc_buf, "SCORE: {d}   |   BEST: {d}", .{ score, high_score });
        rl.DrawText(sc_text, @divTrunc(t.BOARD_SIZE - rl.MeasureText(sc_text, 22), 2), @divTrunc(t.BOARD_SIZE, 2) - 10, 22, rl.RAYWHITE);

        const p1 = "[ENTER] Play Again";
        rl.DrawText(p1, @divTrunc(t.BOARD_SIZE - rl.MeasureText(p1, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 35, 20, rl.GREEN);
        const p2 = "[M / ESC] Main Menu";
        rl.DrawText(p2, @divTrunc(t.BOARD_SIZE - rl.MeasureText(p2, 20), 2), @divTrunc(t.BOARD_SIZE, 2) + 68, 20, rl.LIGHTGRAY);
    }
};
