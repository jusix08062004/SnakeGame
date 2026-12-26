pub const Vector2 = extern struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
};

pub const Color = extern struct {
    r: u8,
    g: u8,
    b: u8,
    a: u8,
};

pub const Rectangle = extern struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
    width: f32 = 0.0,
    height: f32 = 0.0,
};

pub const Image = extern struct {
    data: ?*anyopaque = null,
    width: c_int = 0,
    height: c_int = 0,
    mipmaps: c_int = 0,
    format: c_int = 0,
};

pub const Texture2D = extern struct {
    id: c_uint = 0,
    width: c_int = 0,
    height: c_int = 0,
    mipmaps: c_int = 0,
    format: c_int = 0,
};

pub const RenderTexture2D = extern struct {
    id: c_uint = 0,
    texture: Texture2D = .{},
    depth: Texture2D = .{},
};

pub const Wave = extern struct {
    frameCount: c_uint = 0,
    sampleRate: c_uint = 0,
    sampleSize: c_uint = 0,
    channels: c_uint = 0,
    data: ?*anyopaque = null,
};

pub const AudioStream = extern struct {
    buffer: ?*anyopaque = null,
    processor: ?*anyopaque = null,
    sampleRate: c_uint = 0,
    sampleSize: c_uint = 0,
    channels: c_uint = 0,
};

pub const Sound = extern struct {
    stream: AudioStream = .{},
    frameCount: c_uint = 0,
};

pub const Music = extern struct {
    stream: AudioStream = .{},
    frameCount: c_uint = 0,
    looping: bool = false,
    ctxType: c_int = 0,
    ctxData: ?*anyopaque = null,
};

pub const FLAG_WINDOW_RESIZABLE: c_uint = 0x00000004;
pub const FLAG_VSYNC_HINT: c_uint = 0x00000040;
pub const TEXTURE_FILTER_BILINEAR: c_int = 1;

pub const KEY_NULL: c_int = 0;
pub const KEY_SPACE: c_int = 32;
pub const KEY_A: c_int = 65;
pub const KEY_D: c_int = 68;
pub const KEY_M: c_int = 77;
pub const KEY_P: c_int = 80;
pub const KEY_S: c_int = 83;
pub const KEY_V: c_int = 86;
pub const KEY_W: c_int = 87;
pub const KEY_ESCAPE: c_int = 256;
pub const KEY_ENTER: c_int = 257;
pub const KEY_TAB: c_int = 258;
pub const KEY_RIGHT: c_int = 262;
pub const KEY_LEFT: c_int = 263;
pub const KEY_DOWN: c_int = 264;
pub const KEY_UP: c_int = 265;
pub const KEY_F11: c_int = 300;

pub const LIGHTGRAY = Color{ .r = 200, .g = 200, .b = 200, .a = 255 };
pub const GRAY      = Color{ .r = 130, .g = 130, .b = 130, .a = 255 };
pub const DARKGRAY  = Color{ .r = 80,  .g = 80,  .b = 80,  .a = 255 };
pub const GOLD      = Color{ .r = 255, .g = 203, .b = 0,   .a = 255 };
pub const ORANGE    = Color{ .r = 255, .g = 161, .b = 0,   .a = 255 };
pub const RED       = Color{ .r = 230, .g = 41,  .b = 55,  .a = 255 };
pub const GREEN     = Color{ .r = 0,   .g = 228, .b = 48,  .a = 255 };
pub const SKYBLUE   = Color{ .r = 102, .g = 191, .b = 255, .a = 255 };
pub const BLACK     = Color{ .r = 0,   .g = 0,   .b = 0,   .a = 255 };
pub const WHITE     = Color{ .r = 255, .g = 255, .b = 255, .a = 255 };
pub const RAYWHITE  = Color{ .r = 245, .g = 245, .b = 245, .a = 255 };

pub extern fn SetConfigFlags(flags: c_uint) callconv(.c) void;
pub extern fn InitWindow(width: c_int, height: c_int, title: [*:0]const u8) callconv(.c) void;
pub extern fn CloseWindow() callconv(.c) void;
pub extern fn WindowShouldClose() callconv(.c) bool;
pub extern fn SetTargetFPS(fps: c_int) callconv(.c) void;
pub extern fn SetExitKey(key: c_int) callconv(.c) void;
pub extern fn SetWindowIcon(image: Image) callconv(.c) void;
pub extern fn ToggleBorderlessWindowed() callconv(.c) void;
pub extern fn GetFrameTime() callconv(.c) f32;
pub extern fn GetScreenWidth() callconv(.c) c_int;
pub extern fn GetScreenHeight() callconv(.c) c_int;
pub extern fn GetApplicationDirectory() callconv(.c) [*:0]const u8;
pub extern fn GetRandomValue(min: c_int, max: c_int) callconv(.c) c_int;

pub extern fn BeginDrawing() callconv(.c) void;
pub extern fn EndDrawing() callconv(.c) void;
pub extern fn ClearBackground(color: Color) callconv(.c) void;

pub extern fn LoadRenderTexture(width: c_int, height: c_int) callconv(.c) RenderTexture2D;
pub extern fn UnloadRenderTexture(target: RenderTexture2D) callconv(.c) void;
pub extern fn BeginTextureMode(target: RenderTexture2D) callconv(.c) void;
pub extern fn EndTextureMode() callconv(.c) void;

pub extern fn LoadImageFromMemory(fileType: [*:0]const u8, fileData: [*]const u8, dataSize: c_int) callconv(.c) Image;
pub extern fn UnloadImage(image: Image) callconv(.c) void;
pub extern fn LoadTextureFromImage(image: Image) callconv(.c) Texture2D;
pub extern fn UnloadTexture(texture: Texture2D) callconv(.c) void;
pub extern fn SetTextureFilter(texture: Texture2D, filter: c_int) callconv(.c) void;

pub extern fn DrawRectangle(posX: c_int, posY: c_int, width: c_int, height: c_int, color: Color) callconv(.c) void;
pub extern fn DrawRectangleLinesEx(rec: Rectangle, lineThick: f32, color: Color) callconv(.c) void;
pub extern fn DrawLine(startPosX: c_int, startPosY: c_int, endPosX: c_int, endPosY: c_int, color: Color) callconv(.c) void;
pub extern fn DrawCircle(centerX: c_int, centerY: c_int, radius: f32, color: Color) callconv(.c) void;
pub extern fn DrawTextureRec(texture: Texture2D, source: Rectangle, position: Vector2, tint: Color) callconv(.c) void;
pub extern fn DrawTexturePro(texture: Texture2D, source: Rectangle, dest: Rectangle, origin: Vector2, rotation: f32, tint: Color) callconv(.c) void;
pub extern fn DrawText(text: [*:0]const u8, posX: c_int, posY: c_int, fontSize: c_int, color: Color) callconv(.c) void;
pub extern fn MeasureText(text: [*:0]const u8, fontSize: c_int) callconv(.c) c_int;
pub extern fn Fade(color: Color, alpha: f32) callconv(.c) Color;

pub extern fn InitAudioDevice() callconv(.c) void;
pub extern fn CloseAudioDevice() callconv(.c) void;
pub extern fn SetMasterVolume(volume: f32) callconv(.c) void;
pub extern fn LoadWaveFromMemory(fileType: [*:0]const u8, fileData: [*]const u8, dataSize: c_int) callconv(.c) Wave;
pub extern fn UnloadWave(wave: Wave) callconv(.c) void;
pub extern fn LoadSoundFromWave(wave: Wave) callconv(.c) Sound;
pub extern fn UnloadSound(sound: Sound) callconv(.c) void;
pub extern fn PlaySound(sound: Sound) callconv(.c) void;

pub extern fn LoadMusicStreamFromMemory(fileType: [*:0]const u8, fileData: [*]const u8, dataSize: c_int) callconv(.c) Music;
pub extern fn UnloadMusicStream(music: Music) callconv(.c) void;
pub extern fn PlayMusicStream(music: Music) callconv(.c) void;
pub extern fn UpdateMusicStream(music: Music) callconv(.c) void;
pub extern fn PauseMusicStream(music: Music) callconv(.c) void;
pub extern fn ResumeMusicStream(music: Music) callconv(.c) void;
pub extern fn StopMusicStream(music: Music) callconv(.c) void;

pub extern fn IsKeyPressed(key: c_int) callconv(.c) bool;
