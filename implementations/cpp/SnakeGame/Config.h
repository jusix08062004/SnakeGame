#pragma once

namespace snake {

inline constexpr int CELL_SIZE = 30;
inline constexpr int CELL_COUNT = 20;
inline constexpr int BOARD_SIZE = CELL_SIZE * CELL_COUNT; // 600
inline constexpr int HUD_HEIGHT = 40;
inline constexpr int GAME_WIDTH = BOARD_SIZE;
inline constexpr int GAME_HEIGHT = BOARD_SIZE + HUD_HEIGHT; // 640

inline constexpr float BASE_MOVE_INTERVAL = 0.12f;
inline constexpr float MIN_MOVE_INTERVAL = 0.06f;
inline constexpr float SPEED_STEP_PER_POINT = 0.0008f;

inline constexpr int REGULAR_FRUIT_POINTS = 10;
inline constexpr int BONUS_FRUIT_POINTS = 30;
inline constexpr float BONUS_LIFETIME_SEC = 5.0f;
inline constexpr int BONUS_MIN_DELAY_SEC = 10;
inline constexpr int BONUS_MAX_DELAY_SEC = 15;

enum class Direction {
    STOP = 0,
    LEFT,
    RIGHT,
    UP,
    DOWN
};

enum class GameState {
    MENU,
    PLAYING,
    PAUSED,
    GAMEOVER_SCREEN,
    VICTORY_SCREEN
};

enum class GameMode {
    WRAP = 0,
    WALLS
};

struct SnakeSegment {
    int x = 0;
    int y = 0;
    Direction dir = Direction::STOP;
};

struct FoodPoint {
    int x = 0;
    int y = 0;
};

struct Particle {
    float x = 0.0f;
    float y = 0.0f;
    float vx = 0.0f;
    float vy = 0.0f;
    float life = 0.0f;
    float maxLife = 0.0f;
    float radius = 3.0f;
    unsigned char r = 255;
    unsigned char g = 255;
    unsigned char b = 255;
};

struct FloatingText {
    float x = 0.0f;
    float y = 0.0f;
    float life = 0.0f;
    float maxLife = 0.0f;
    int points = 0;
    bool isBonus = false;
};

struct StepEvents {
    bool ateFruit = false;
    bool ateBonus = false;
    bool crashed = false;
    bool won = false;
};

} // namespace snake
