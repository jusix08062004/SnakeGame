pub const GRID_COLS: i32 = 20;
pub const GRID_ROWS: i32 = 20;
pub const CELL_SIZE: i32 = 30;
pub const BOARD_SIZE: i32 = GRID_COLS * CELL_SIZE; // 600
pub const HUD_HEIGHT: i32 = 40;
pub const GAME_WIDTH: i32 = BOARD_SIZE;
pub const GAME_HEIGHT: i32 = BOARD_SIZE + HUD_HEIGHT; // 640

pub const BASE_STEP_SEC: f32 = 0.145;
pub const MIN_STEP_SEC: f32 = 0.068;
pub const SPEED_ACCEL_PER_APPLE: f32 = 0.0022;
pub const BONUS_LIFETIME_SEC: f32 = 6.5;
pub const MAX_PARTICLES: usize = 96;
pub const MAX_POPUPS: usize = 16;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Direction {
    Stop,
    Left,
    Right,
    Up,
    Down,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum GameMode {
    Wrap,
    Walls,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum GameState {
    Menu,
    Playing,
    Paused,
    GameOver,
    Victory,
}

#[derive(Clone, Copy)]
pub struct Segment {
    pub x: i32,
    pub y: i32,
    pub dir: Direction,
}

#[derive(Clone, Copy, Default)]
pub struct Cell {
    pub x: i32,
    pub y: i32,
}

#[derive(Clone, Copy)]
pub struct Particle {
    pub x: f32,
    pub y: f32,
    pub vx: f32,
    pub vy: f32,
    pub life: f32,
    pub max_life: f32,
    pub radius: f32,
    pub r: u8,
    pub g: u8,
    pub b: u8,
}

#[derive(Clone, Copy)]
pub struct FloatingText {
    pub x: f32,
    pub y: f32,
    pub vy: f32,
    pub life: f32,
    pub max_life: f32,
    pub points: i32,
    pub is_bonus: bool,
}

#[derive(Default)]
pub struct StepEvents {
    pub ate_fruit: bool,
    pub ate_bonus: bool,
    pub crashed: bool,
    pub won: bool,
}
