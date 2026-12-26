#![windows_subsystem = "windows"]

mod audio;
mod renderer;
mod storage;
mod types;
mod world;

use raylib::prelude::*;

use audio::AudioManager;
use renderer::Renderer;
use types::{Direction, GameMode, GameState, GAME_HEIGHT, GAME_WIDTH};
use world::SnakeWorld;

const ICON_PNG_DATA: &[u8] = include_bytes!("../resources/snake.png");

fn main() {
    let (mut rl, thread) = raylib::init()
        .size(GAME_WIDTH, GAME_HEIGHT)
        .title("Rust Snake Game")
        .vsync()
        .resizable()
        .build();

    rl.set_target_fps(60);
    rl.set_exit_key(None);

    let icon = Image::load_image_from_mem(".png", ICON_PNG_DATA).expect("icon load failed");
    rl.set_window_icon(&icon);

    let mut state = GameState::Menu;
    let mut selected_mode = GameMode::Wrap;
    let mut high_score = storage::load_high_score(selected_mode);
    let mut exit_requested = false;

    let mut audio = AudioManager::new();
    let mut renderer = Renderer::new(&mut rl, &thread);
    let mut world = SnakeWorld::new(&rl);

    while !exit_requested && !rl.window_should_close() {
        if rl.is_key_pressed(KeyboardKey::KEY_F11) {
            rl.toggle_borderless_windowed();
        }
        if rl.is_key_pressed(KeyboardKey::KEY_V) {
            audio.toggle_mute();
        }

        match state {
            GameState::Menu => {
                if rl.is_key_pressed(KeyboardKey::KEY_TAB) {
                    selected_mode = match selected_mode {
                        GameMode::Wrap => GameMode::Walls,
                        GameMode::Walls => GameMode::Wrap,
                    };
                    high_score = storage::load_high_score(selected_mode);
                }
                if rl.is_key_pressed(KeyboardKey::KEY_ENTER) || rl.is_key_pressed(KeyboardKey::KEY_SPACE) {
                    high_score = storage::load_high_score(selected_mode);
                    world.reset(selected_mode, &rl);
                    audio.start_music();
                    state = GameState::Playing;
                }
                if rl.is_key_pressed(KeyboardKey::KEY_ESCAPE) {
                    exit_requested = true;
                }
            }
            GameState::Playing => {
                if rl.is_key_pressed(KeyboardKey::KEY_ESCAPE) || rl.is_key_pressed(KeyboardKey::KEY_P) {
                    state = GameState::Paused;
                    audio.pause_music();
                } else {
                    if rl.is_key_pressed(KeyboardKey::KEY_A) || rl.is_key_pressed(KeyboardKey::KEY_LEFT) {
                        world.queue_direction(Direction::Left);
                    }
                    if rl.is_key_pressed(KeyboardKey::KEY_D) || rl.is_key_pressed(KeyboardKey::KEY_RIGHT) {
                        world.queue_direction(Direction::Right);
                    }
                    if rl.is_key_pressed(KeyboardKey::KEY_W) || rl.is_key_pressed(KeyboardKey::KEY_UP) {
                        world.queue_direction(Direction::Up);
                    }
                    if rl.is_key_pressed(KeyboardKey::KEY_S) || rl.is_key_pressed(KeyboardKey::KEY_DOWN) {
                        world.queue_direction(Direction::Down);
                    }
                }
            }
            GameState::Paused => {
                if rl.is_key_pressed(KeyboardKey::KEY_ESCAPE)
                    || rl.is_key_pressed(KeyboardKey::KEY_P)
                    || rl.is_key_pressed(KeyboardKey::KEY_ENTER)
                    || rl.is_key_pressed(KeyboardKey::KEY_SPACE)
                {
                    state = GameState::Playing;
                    audio.resume_music();
                } else if rl.is_key_pressed(KeyboardKey::KEY_M) {
                    audio.stop_music();
                    state = GameState::Menu;
                }
            }
            GameState::GameOver | GameState::Victory => {
                if rl.is_key_pressed(KeyboardKey::KEY_ENTER) {
                    high_score = storage::load_high_score(selected_mode);
                    world.reset(selected_mode, &rl);
                    audio.start_music();
                    state = GameState::Playing;
                } else if rl.is_key_pressed(KeyboardKey::KEY_M) || rl.is_key_pressed(KeyboardKey::KEY_ESCAPE) {
                    audio.stop_music();
                    state = GameState::Menu;
                }
            }
        }

        audio.update();
        let dt = rl.get_frame_time();

        match state {
            GameState::Playing => {
                let ev = world.update(dt, true, &rl);
                if ev.ate_fruit || ev.ate_bonus {
                    audio.play_eat();
                    if world.score > high_score {
                        high_score = world.score;
                        storage::save_high_score(selected_mode, high_score);
                    }
                }
                if ev.crashed {
                    audio.stop_music();
                    audio.play_gameover();
                    if world.score > high_score {
                        high_score = world.score;
                        storage::save_high_score(selected_mode, high_score);
                    }
                    state = GameState::GameOver;
                } else if ev.won {
                    audio.stop_music();
                    if world.score > high_score {
                        high_score = world.score;
                        storage::save_high_score(selected_mode, high_score);
                    }
                    state = GameState::Victory;
                }
            }
            GameState::Menu | GameState::GameOver | GameState::Victory => {
                world.update(dt, false, &rl);
            }
            GameState::Paused => {}
        }

        renderer.draw(&mut rl, &thread, &world, state, selected_mode, high_score, audio.muted);
    }
}
