#include "../include/raylib.h"
#include <math.h>

#define EXPORT __declspec(dllexport)

extern const unsigned char ASSET_SNAKE_BODY_PNG[];
extern const int ASSET_SNAKE_BODY_PNG_LEN;
extern const unsigned char ASSET_SNAKE_ICON_PNG[];
extern const int ASSET_SNAKE_ICON_PNG_LEN;
extern const unsigned char ASSET_EAT_WAV[];
extern const int ASSET_EAT_WAV_LEN;
extern const unsigned char ASSET_GAMEOVER_WAV[];
extern const int ASSET_GAMEOVER_WAV_LEN;
extern const unsigned char ASSET_BG_MP3[];
extern const int ASSET_BG_MP3_LEN;

static RenderTexture2D g_canvas;
static Texture2D g_spriteSheet;
static Rectangle g_tiles[9];

static Sound g_eatSound;
static Sound g_gameOverSound;
static Music g_bgMusic;

EXPORT void rl_init_all(int width, int height, const char* title) {
    InitWindow(width, height, title);
    SetTargetFPS(60);
    SetWindowState(FLAG_WINDOW_RESIZABLE);
    SetExitKey(KEY_NULL);

    Image icon = LoadImageFromMemory(".png", ASSET_SNAKE_ICON_PNG, ASSET_SNAKE_ICON_PNG_LEN);
    SetWindowIcon(icon);
    UnloadImage(icon);

    Image bodyImg = LoadImageFromMemory(".png", ASSET_SNAKE_BODY_PNG, ASSET_SNAKE_BODY_PNG_LEN);
    g_spriteSheet = LoadTextureFromImage(bodyImg);
    SetTextureFilter(g_spriteSheet, TEXTURE_FILTER_BILINEAR);
    UnloadImage(bodyImg);

    g_canvas = LoadRenderTexture(width, height);
    SetTextureFilter(g_canvas.texture, TEXTURE_FILTER_BILINEAR);

    float stride = (float)g_spriteSheet.width / 3.0f;
    float pad = stride * (8.0f / 144.0f);
    float tile = stride - 2.0f * pad;
    g_tiles[0] = (Rectangle){ 0.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    g_tiles[1] = (Rectangle){ 0.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    g_tiles[2] = (Rectangle){ 2.0f * stride + pad, 2.0f * stride + pad, tile, tile };
    g_tiles[3] = (Rectangle){ 1.0f * stride + pad, 2.0f * stride + pad, tile, tile };
    g_tiles[4] = (Rectangle){ 0.0f * stride + pad, 2.0f * stride + pad, tile, tile };
    g_tiles[5] = (Rectangle){ 1.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    g_tiles[6] = (Rectangle){ 2.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    g_tiles[7] = (Rectangle){ 1.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    g_tiles[8] = (Rectangle){ 2.0f * stride + pad, 1.0f * stride + pad, tile, tile };

    InitAudioDevice();
    Wave eatWave = LoadWaveFromMemory(".wav", ASSET_EAT_WAV, ASSET_EAT_WAV_LEN);
    g_eatSound = LoadSoundFromWave(eatWave);
    UnloadWave(eatWave);

    Wave goWave = LoadWaveFromMemory(".wav", ASSET_GAMEOVER_WAV, ASSET_GAMEOVER_WAV_LEN);
    g_gameOverSound = LoadSoundFromWave(goWave);
    UnloadWave(goWave);

    g_bgMusic = LoadMusicStreamFromMemory(".mp3", ASSET_BG_MP3, ASSET_BG_MP3_LEN);
    g_bgMusic.looping = true;
    SetMasterVolume(1.0f);
}

EXPORT void rl_shutdown_all(void) {
    UnloadRenderTexture(g_canvas);
    UnloadTexture(g_spriteSheet);
    UnloadSound(g_eatSound);
    UnloadSound(g_gameOverSound);
    UnloadMusicStream(g_bgMusic);
    CloseAudioDevice();
    CloseWindow();
}

EXPORT int rl_window_should_close(void) { return WindowShouldClose() ? 1 : 0; }
EXPORT int rl_is_key_pressed(int key) { return IsKeyPressed(key) ? 1 : 0; }
EXPORT void rl_toggle_fullscreen(void) { ToggleBorderlessWindowed(); }
EXPORT double rl_get_frame_time(void) { return (double)GetFrameTime(); }
EXPORT int rl_get_random(int minVal, int maxVal) { return GetRandomValue(minVal, maxVal); }
EXPORT const char* rl_app_dir(void) { return GetApplicationDirectory(); }

EXPORT void rl_begin_canvas(int r, int g, int b) {
    BeginTextureMode(g_canvas);
    ClearBackground((Color){ (unsigned char)r, (unsigned char)g, (unsigned char)b, 255 });
}

EXPORT void rl_present_canvas(int gameWidth, int gameHeight) {
    EndTextureMode();
    BeginDrawing();
    ClearBackground(BLACK);

    float scaleX = (float)GetScreenWidth() / (float)gameWidth;
    float scaleY = (float)GetScreenHeight() / (float)gameHeight;
    float scale = (scaleX < scaleY) ? scaleX : scaleY;
    float destW = (float)gameWidth * scale;
    float destH = (float)gameHeight * scale;
    float offsetX = ((float)GetScreenWidth() - destW) * 0.5f;
    float offsetY = ((float)GetScreenHeight() - destH) * 0.5f;

    Rectangle src = { 0.0f, 0.0f, (float)g_canvas.texture.width, -(float)g_canvas.texture.height };
    Rectangle dest = { offsetX, offsetY, destW, destH };
    DrawTexturePro(g_canvas.texture, src, dest, (Vector2){ 0.0f, 0.0f }, 0.0f, WHITE);
    EndDrawing();
}

EXPORT void rl_draw_rect(int x, int y, int w, int h, int r, int g, int b, int a) {
    DrawRectangle(x, y, w, h, (Color){ (unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a });
}

EXPORT void rl_draw_rect_lines(double x, double y, double w, double h, double thick, int r, int g, int b, int a) {
    DrawRectangleLinesEx(
        (Rectangle){ (float)x, (float)y, (float)w, (float)h },
        (float)thick,
        (Color){ (unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a }
    );
}

EXPORT void rl_draw_line(int x1, int y1, int x2, int y2, int r, int g, int b, int a) {
    DrawLine(x1, y1, x2, y2, (Color){ (unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a });
}

EXPORT void rl_draw_circle(int cx, int cy, double radius, int r, int g, int b, int a) {
    DrawCircle(cx, cy, (float)radius, (Color){ (unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a });
}

EXPORT void rl_draw_sprite(int tileId, double cx, double cy, double w, double h, double ox, double oy, double rotation, int r, int g, int b, int a) {
    if (tileId < 0 || tileId > 8) return;
    DrawTexturePro(
        g_spriteSheet,
        g_tiles[tileId],
        (Rectangle){ (float)cx, (float)cy, (float)w, (float)h },
        (Vector2){ (float)ox, (float)oy },
        (float)rotation,
        (Color){ (unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a }
    );
}

EXPORT void rl_draw_text(const char* text, int x, int y, int fontSize, int r, int g, int b, int a) {
    DrawText(text, x, y, fontSize, (Color){ (unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a });
}

EXPORT int rl_measure_text(const char* text, int fontSize) {
    return MeasureText(text, fontSize);
}

EXPORT void rl_audio_update(void) { UpdateMusicStream(g_bgMusic); }
EXPORT void rl_audio_start_music(void) { StopMusicStream(g_bgMusic); PlayMusicStream(g_bgMusic); }
EXPORT void rl_audio_pause_music(void) { PauseMusicStream(g_bgMusic); }
EXPORT void rl_audio_resume_music(void) { ResumeMusicStream(g_bgMusic); }
EXPORT void rl_audio_stop_music(void) { StopMusicStream(g_bgMusic); }
EXPORT void rl_audio_play_eat(void) { PlaySound(g_eatSound); }
EXPORT void rl_audio_play_gameover(void) { PlaySound(g_gameOverSound); }
EXPORT void rl_audio_set_volume(double vol) { SetMasterVolume((float)vol); }
