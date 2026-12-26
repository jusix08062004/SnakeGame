module snake::types;

const int CELL_SIZE = 30;
const int CELL_COUNT = 20;
const int MAX_CELLS = CELL_COUNT * CELL_COUNT;
const int BOARD_SIZE = CELL_SIZE * CELL_COUNT; // 600
const int HUD_HEIGHT = 40;
const int GAME_WIDTH = BOARD_SIZE;
const int GAME_HEIGHT = BOARD_SIZE + HUD_HEIGHT; // 640

const float BASE_MOVE_INTERVAL = 0.12f;
const float MIN_MOVE_INTERVAL = 0.06f;
const float SPEED_STEP_PER_POINT = 0.0008f;

const int REGULAR_FRUIT_POINTS = 10;
const int BONUS_FRUIT_POINTS = 30;
const float BONUS_LIFETIME_SEC = 5.0f;
const int BONUS_MIN_DELAY_SEC = 10;
const int BONUS_MAX_DELAY_SEC = 15;

enum Direction : int {
    STOP,
    LEFT,
    RIGHT,
    UP,
    DOWN
}

enum GameState : int {
    MENU,
    PLAYING,
    PAUSED,
    GAMEOVER_SCREEN,
    VICTORY_SCREEN
}

enum GameMode : int {
    WRAP,
    WALLS
}

struct SnakeSegment {
    int x;
    int y;
    Direction dir;
}

struct FoodPoint {
    int x;
    int y;
}

struct Particle {
    float x;
    float y;
    float vx;
    float vy;
    float life;
    float max_life;
    float radius;
    char r;
    char g;
    char b;
}

struct FloatingText {
    float x;
    float y;
    float life;
    float max_life;
    int points;
    bool is_bonus;
}

struct StepEvents {
    bool ate_fruit;
    bool ate_bonus;
    bool crashed;
    bool won;
}
