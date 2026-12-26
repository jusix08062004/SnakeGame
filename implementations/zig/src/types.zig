pub const CELL_SIZE: i32 = 30;
pub const CELL_COUNT: i32 = 20;
pub const MAX_CELLS: usize = @intCast(CELL_COUNT * CELL_COUNT);
pub const BOARD_SIZE: i32 = CELL_SIZE * CELL_COUNT; // 600
pub const HUD_HEIGHT: i32 = 40;
pub const GAME_WIDTH: i32 = BOARD_SIZE;
pub const GAME_HEIGHT: i32 = BOARD_SIZE + HUD_HEIGHT; // 640

pub const BASE_MOVE_INTERVAL: f32 = 0.12;
pub const MIN_MOVE_INTERVAL: f32 = 0.06;
pub const SPEED_STEP_PER_POINT: f32 = 0.0008;

pub const REGULAR_FRUIT_POINTS: i32 = 10;
pub const BONUS_FRUIT_POINTS: i32 = 30;
pub const BONUS_LIFETIME_SEC: f32 = 5.0;
pub const BONUS_MIN_DELAY_SEC: i32 = 10;
pub const BONUS_MAX_DELAY_SEC: i32 = 15;

pub const Direction = enum(u8) {
    stop = 0,
    left,
    right,
    up,
    down,
};

pub const GameState = enum(u8) {
    menu,
    playing,
    paused,
    gameover_screen,
    victory_screen,
};

pub const GameMode = enum(u8) {
    wrap = 0,
    walls,
};

pub const SnakeSegment = struct {
    x: i32 = 0,
    y: i32 = 0,
    dir: Direction = .stop,
};

pub const FoodPoint = struct {
    x: i32 = 0,
    y: i32 = 0,
};

pub const Particle = struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
    vx: f32 = 0.0,
    vy: f32 = 0.0,
    life: f32 = 0.0,
    max_life: f32 = 0.0,
    radius: f32 = 3.0,
    r: u8 = 255,
    g: u8 = 255,
    b: u8 = 255,
};

pub const FloatingText = struct {
    x: f32 = 0.0,
    y: f32 = 0.0,
    life: f32 = 0.0,
    max_life: f32 = 0.0,
    points: i32 = 0,
    is_bonus: bool = false,
};

pub const StepEvents = struct {
    ate_fruit: bool = false,
    ate_bonus: bool = false,
    crashed: bool = false,
    won: bool = false,
};
