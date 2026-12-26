const rl = @import("../lib/raylib-zig/raylib.zig");
const t = @import("types.zig");
const std = @import("std");

extern fn fopen(filename: [*:0]const u8, mode: [*:0]const u8) callconv(.c) ?*anyopaque;
extern fn fclose(stream: *anyopaque) callconv(.c) c_int;
extern fn fread(ptr: [*]u8, size: usize, count: usize, stream: *anyopaque) callconv(.c) usize;
extern fn fwrite(ptr: [*]const u8, size: usize, count: usize, stream: *anyopaque) callconv(.c) usize;

fn buildScorePath(mode: t.GameMode, buf: []u8) [*:0]const u8 {
    const app_dir = rl.getApplicationDirectory();
    const fname = if (mode == .wrap) "highscore.txt" else "highscore_walls.txt";
    if (buf.len == 0) return "highscore.txt";
    const s = std.fmt.bufPrint(buf[0 .. buf.len - 1], "{s}{s}", .{ app_dir, fname }) catch return "highscore.txt";
    buf[s.len] = 0;
    return @ptrCast(buf.ptr);
}

pub fn loadHighScore(mode: t.GameMode) i32 {
    var path_buf: [1024]u8 = undefined;
    const path = buildScorePath(mode, &path_buf);
    const f = fopen(path, "rb") orelse return 0;
    defer _ = fclose(f);

    var raw: [32]u8 = undefined;
    const n = fread(&raw, 1, raw.len, f);
    if (n == 0) return 0;
    const trimmed = std.mem.trim(u8, raw[0..n], " \r\n\t");
    const parsed = std.fmt.parseInt(i32, trimmed, 10) catch return 0;
    return if (parsed >= 0) parsed else 0;
}

pub fn saveHighScore(mode: t.GameMode, score: i32) void {
    if (score < 0) return;
    var path_buf: [1024]u8 = undefined;
    const path = buildScorePath(mode, &path_buf);
    const f = fopen(path, "wb") orelse return;
    defer _ = fclose(f);

    var txt_buf: [32]u8 = undefined;
    const txt = std.fmt.bufPrint(&txt_buf, "{d}", .{score}) catch return;
    _ = fwrite(txt.ptr, 1, txt.len, f);
}
