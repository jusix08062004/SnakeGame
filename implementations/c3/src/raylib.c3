module raylib;

struct Vector2 {
    float x;
    float y;
}

struct Color {
    char r;
    char g;
    char b;
    char a;
}

struct Rectangle {
    float x;
    float y;
    float width;
    float height;
}

struct Image {
    void* data;
    int width;
    int height;
    int mipmaps;
    int format;
}

struct Texture2D {
    uint id;
    int width;
    int height;
    int mipmaps;
    int format;
}

struct RenderTexture2D {
    uint id;
    Texture2D texture;
    Texture2D depth;
}

struct Wave {
    uint frame_count;
    uint sample_rate;
    uint sample_size;
    uint channels;
    void* data;
}

struct AudioStream {
    void* buffer;
    void* processor;
    uint sample_rate;
    uint sample_size;
    uint channels;
}

struct Sound {
    AudioStream stream;
    uint frame_count;
}

struct Music {
    AudioStream stream;
    uint frame_count;
    bool looping;
    int ctx_type;
    void* ctx_data;
}

const uint FLAG_WINDOW_RESIZABLE = 0x00000004;
const uint FLAG_VSYNC_HINT = 0x00000040;
const int TEXTURE_FILTER_BILINEAR = 1;

const int KEY_NULL = 0;
const int KEY_SPACE = 32;
const int KEY_A = 65;
const int KEY_D = 68;
const int KEY_M = 77;
const int KEY_P = 80;
const int KEY_S = 83;
const int KEY_V = 86;
const int KEY_W = 87;
const int KEY_ESCAPE = 256;
const int KEY_ENTER = 257;
const int KEY_TAB = 258;
const int KEY_RIGHT = 262;
const int KEY_LEFT = 263;
const int KEY_DOWN = 264;
const int KEY_UP = 265;
const int KEY_F11 = 300;

const Color LIGHTGRAY = { 200, 200, 200, 255 };
const Color GRAY      = { 130, 130, 130, 255 };
const Color DARKGRAY  = { 80,  80,  80,  255 };
const Color GOLD      = { 255, 203, 0,   255 };
const Color ORANGE    = { 255, 161, 0,   255 };
const Color RED       = { 230, 41,  55,  255 };
const Color GREEN     = { 0,   228, 48,  255 };
const Color SKYBLUE   = { 102, 191, 255, 255 };
const Color BLACK     = { 0,   0,   0,   255 };
const Color WHITE     = { 255, 255, 255, 255 };
const Color RAYWHITE  = { 245, 245, 245, 255 };

extern fn void init_window(int width, int height, ZString title) @cname("InitWindow");
extern fn void close_window() @cname("CloseWindow");
extern fn bool window_should_close() @cname("WindowShouldClose");
extern fn void set_target_fps(int fps) @cname("SetTargetFPS");
extern fn void set_config_flags(uint flags) @cname("SetConfigFlags");
extern fn void set_window_state(uint flags) @cname("SetWindowState");
extern fn void set_exit_key(int key) @cname("SetExitKey");
extern fn void set_window_icon(Image image) @cname("SetWindowIcon");
extern fn void toggle_borderless_windowed() @cname("ToggleBorderlessWindowed");
extern fn float get_frame_time() @cname("GetFrameTime");
extern fn int get_screen_width() @cname("GetScreenWidth");
extern fn int get_screen_height() @cname("GetScreenHeight");
extern fn ZString get_application_directory() @cname("GetApplicationDirectory");
extern fn int get_random_value(int min, int max) @cname("GetRandomValue");

extern fn void begin_drawing() @cname("BeginDrawing");
extern fn void end_drawing() @cname("EndDrawing");
extern fn void clear_background(Color color) @cname("ClearBackground");

extern fn RenderTexture2D load_render_texture(int width, int height) @cname("LoadRenderTexture");
extern fn void unload_render_texture(RenderTexture2D target) @cname("UnloadRenderTexture");
extern fn void begin_texture_mode(RenderTexture2D target) @cname("BeginTextureMode");
extern fn void end_texture_mode() @cname("EndTextureMode");

extern fn Image load_image_from_memory(ZString file_type, char* file_data, int data_size) @cname("LoadImageFromMemory");
extern fn void unload_image(Image image) @cname("UnloadImage");
extern fn Texture2D load_texture_from_image(Image image) @cname("LoadTextureFromImage");
extern fn void unload_texture(Texture2D texture) @cname("UnloadTexture");
extern fn void set_texture_filter(Texture2D texture, int filter) @cname("SetTextureFilter");

extern fn void draw_rectangle(int pos_x, int pos_y, int width, int height, Color color) @cname("DrawRectangle");
extern fn void draw_rectangle_lines_ex(Rectangle rec, float line_thick, Color color) @cname("DrawRectangleLinesEx");
extern fn void draw_line(int start_x, int start_y, int end_x, int end_y, Color color) @cname("DrawLine");
extern fn void draw_circle(int center_x, int center_y, float radius, Color color) @cname("DrawCircle");
extern fn void draw_texture_rec(Texture2D texture, Rectangle source, Vector2 position, Color tint) @cname("DrawTextureRec");
extern fn void draw_texture_pro(Texture2D texture, Rectangle source, Rectangle dest, Vector2 origin, float rotation, Color tint) @cname("DrawTexturePro");
extern fn void draw_text(ZString text, int pos_x, int pos_y, int font_size, Color color) @cname("DrawText");
extern fn int measure_text(ZString text, int font_size) @cname("MeasureText");
extern fn Color fade(Color color, float alpha) @cname("Fade");

extern fn void init_audio_device() @cname("InitAudioDevice");
extern fn void close_audio_device() @cname("CloseAudioDevice");
extern fn void set_master_volume(float volume) @cname("SetMasterVolume");
extern fn Wave load_wave_from_memory(ZString file_type, char* file_data, int data_size) @cname("LoadWaveFromMemory");
extern fn void unload_wave(Wave wave) @cname("UnloadWave");
extern fn Sound load_sound_from_wave(Wave wave) @cname("LoadSoundFromWave");
extern fn void unload_sound(Sound sound) @cname("UnloadSound");
extern fn void play_sound(Sound sound) @cname("PlaySound");

extern fn Music load_music_stream_from_memory(ZString file_type, char* file_data, int data_size) @cname("LoadMusicStreamFromMemory");
extern fn void unload_music_stream(Music music) @cname("UnloadMusicStream");
extern fn void play_music_stream(Music music) @cname("PlayMusicStream");
extern fn void update_music_stream(Music music) @cname("UpdateMusicStream");
extern fn void pause_music_stream(Music music) @cname("PauseMusicStream");
extern fn void resume_music_stream(Music music) @cname("ResumeMusicStream");
extern fn void stop_music_stream(Music music) @cname("StopMusicStream");

extern fn bool is_key_pressed(int key) @cname("IsKeyPressed");
