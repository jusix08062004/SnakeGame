unit module Snake::Config;

constant CELL_SIZE is export = 30;
constant CELL_COUNT is export = 20;
constant MAX_CELLS is export = CELL_COUNT * CELL_COUNT;
constant BOARD_SIZE is export = CELL_SIZE * CELL_COUNT;
constant HUD_HEIGHT is export = 40;
constant GAME_WIDTH is export = BOARD_SIZE;
constant GAME_HEIGHT is export = BOARD_SIZE + HUD_HEIGHT;

constant BASE_MOVE_INTERVAL is export = 0.12e0;
constant MIN_MOVE_INTERVAL is export = 0.06e0;
constant SPEED_STEP_PER_POINT is export = 0.0008e0;

constant REGULAR_FRUIT_POINTS is export = 10;
constant BONUS_FRUIT_POINTS is export = 30;
constant BONUS_LIFETIME_SEC is export = 5.0e0;
constant BONUS_MIN_DELAY_SEC is export = 10;
constant BONUS_MAX_DELAY_SEC is export = 15;

constant TILE_HEAD is export = 0;
constant TILE_HEAD_DEAD is export = 1;
constant TILE_STRAIGHT is export = 2;
constant TILE_TAIL is export = 3;
constant TILE_FRUIT is export = 4;
constant TILE_CORNER_TL is export = 5;
constant TILE_CORNER_TR is export = 6;
constant TILE_CORNER_BL is export = 7;
constant TILE_CORNER_BR is export = 8;

constant KEY_SPACE is export = 32;
constant KEY_A is export = 65;
constant KEY_D is export = 68;
constant KEY_M is export = 77;
constant KEY_P is export = 80;
constant KEY_S is export = 83;
constant KEY_V is export = 86;
constant KEY_W is export = 87;
constant KEY_ESCAPE is export = 256;
constant KEY_ENTER is export = 257;
constant KEY_TAB is export = 258;
constant KEY_RIGHT is export = 262;
constant KEY_LEFT is export = 263;
constant KEY_DOWN is export = 264;
constant KEY_UP is export = 265;
constant KEY_F11 is export = 300;

enum Direction is export (
    DIR_STOP  => 0,
    DIR_LEFT  => 1,
    DIR_RIGHT => 2,
    DIR_UP    => 3,
    DIR_DOWN  => 4,
);

enum GameState is export (
    STATE_MENU     => 0,
    STATE_PLAYING  => 1,
    STATE_PAUSED   => 2,
    STATE_GAMEOVER => 3,
    STATE_VICTORY  => 4,
);

enum GameMode is export (
    MODE_WRAP  => 0,
    MODE_WALLS => 1,
);

class SnakeSegment is export {
    has Int $.x is rw = 0;
    has Int $.y is rw = 0;
    has Int $.dir is rw = 0;
}

class FoodPoint is export {
    has Int $.x is rw = 0;
    has Int $.y is rw = 0;
}

class Particle is export {
    has Num $.x is rw = 0e0;
    has Num $.y is rw = 0e0;
    has Num $.vx is rw = 0e0;
    has Num $.vy is rw = 0e0;
    has Num $.life is rw = 0e0;
    has Num $.max-life is rw = 0e0;
    has Num $.radius is rw = 3e0;
    has Int $.r is rw = 255;
    has Int $.g is rw = 255;
    has Int $.b is rw = 255;
}

class FloatingText is export {
    has Num $.x is rw = 0e0;
    has Num $.y is rw = 0e0;
    has Num $.life is rw = 0e0;
    has Num $.max-life is rw = 0e0;
    has Int $.points is rw = 0;
    has Bool $.is-bonus is rw = False;
}

class StepEvents is export {
    has Bool $.ate-fruit is rw = False;
    has Bool $.ate-bonus is rw = False;
    has Bool $.crashed is rw = False;
    has Bool $.won is rw = False;
}
