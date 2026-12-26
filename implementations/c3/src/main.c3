module snake::app;
import snake::types;
import snake::world;
import snake::storage;
import snake::audio;
import snake::renderer;
import raylib55::rl;

const char[*] ICON_PNG_DATA = $embed("../resources/snake.png");

struct SnakeGame {
    GameState state;
    GameMode selected_mode;
    int high_score;
    bool exit_requested;
    AudioManager audio;
    Renderer renderer;
    SnakeWorld world;
}

fn void SnakeGame.init(&self) {
    rl::set_config_flags(rl::RLConfigFlag.VSYNC_HINT | rl::RLConfigFlag.WINDOW_RESIZABLE);
    rl::init_window(types::GAME_WIDTH, types::GAME_HEIGHT, "C3 Snake Game");
    rl::set_target_fps(60);
    rl::set_exit_key(rl::RLKeyboardKey.NONE);

    RLImage icon = rl::load_image_from_memory(".png", &ICON_PNG_DATA[0], ICON_PNG_DATA.len);
    rl::set_window_icon(icon);
    rl::unload_image(icon);

    self.audio.init();
    self.renderer.init();

    self.state = GameState.MENU;
    self.selected_mode = GameMode.WRAP;
    self.exit_requested = false;
    self.high_score = storage::load_high_score(self.selected_mode);
    self.world.reset(self.selected_mode);
}

fn void SnakeGame.deinit(&self) {
    self.renderer.deinit();
    self.audio.deinit();
    rl::close_window();
}

fn void SnakeGame.start_new_run(&self) {
    self.high_score = storage::load_high_score(self.selected_mode);
    self.world.reset(self.selected_mode);
    self.audio.start_music();
    self.state = GameState.PLAYING;
}

fn void SnakeGame.handle_events(&self) {
    if (rl::is_key_pressed(rl::RLKeyboardKey.F11)) rl::toggle_borderless_windowed();
    if (rl::is_key_pressed(rl::RLKeyboardKey.V)) self.audio.toggle_mute();

    if (self.state == GameState.MENU) {
        if (rl::is_key_pressed(rl::RLKeyboardKey.TAB)) {
            self.selected_mode = (self.selected_mode == GameMode.WRAP) ? GameMode.WALLS : GameMode.WRAP;
            self.high_score = storage::load_high_score(self.selected_mode);
        }
        if (rl::is_key_pressed(rl::RLKeyboardKey.ENTER) || rl::is_key_pressed(rl::RLKeyboardKey.SPACE)) {
            self.start_new_run();
        }
        if (rl::is_key_pressed(rl::RLKeyboardKey.ESCAPE)) {
            self.exit_requested = true;
        }
    } else if (self.state == GameState.PLAYING) {
        if (rl::is_key_pressed(rl::RLKeyboardKey.ESCAPE) || rl::is_key_pressed(rl::RLKeyboardKey.P)) {
            self.state = GameState.PAUSED;
            self.audio.pause_music();
            return;
        }
        if (rl::is_key_pressed(rl::RLKeyboardKey.A) || rl::is_key_pressed(rl::RLKeyboardKey.LEFT))  self.world.queue_direction(Direction.LEFT);
        if (rl::is_key_pressed(rl::RLKeyboardKey.D) || rl::is_key_pressed(rl::RLKeyboardKey.RIGHT)) self.world.queue_direction(Direction.RIGHT);
        if (rl::is_key_pressed(rl::RLKeyboardKey.W) || rl::is_key_pressed(rl::RLKeyboardKey.UP))    self.world.queue_direction(Direction.UP);
        if (rl::is_key_pressed(rl::RLKeyboardKey.S) || rl::is_key_pressed(rl::RLKeyboardKey.DOWN))  self.world.queue_direction(Direction.DOWN);
    } else if (self.state == GameState.PAUSED) {
        if (rl::is_key_pressed(rl::RLKeyboardKey.ESCAPE) || rl::is_key_pressed(rl::RLKeyboardKey.P) ||
            rl::is_key_pressed(rl::RLKeyboardKey.ENTER) || rl::is_key_pressed(rl::RLKeyboardKey.SPACE)) {
            self.state = GameState.PLAYING;
            self.audio.resume_music();
        } else if (rl::is_key_pressed(rl::RLKeyboardKey.M)) {
            self.audio.stop_music();
            self.state = GameState.MENU;
        }
    } else if (self.state == GameState.GAMEOVER_SCREEN || self.state == GameState.VICTORY_SCREEN) {
        if (rl::is_key_pressed(rl::RLKeyboardKey.ENTER)) {
            self.start_new_run();
        } else if (rl::is_key_pressed(rl::RLKeyboardKey.M) || rl::is_key_pressed(rl::RLKeyboardKey.ESCAPE)) {
            self.audio.stop_music();
            self.state = GameState.MENU;
        }
    }
}

fn void SnakeGame.update(&self, float dt) {
    self.audio.update();

    StepEvents events;
    if (self.state == GameState.MENU) {
        self.world.update(dt, &events);
        return;
    }

    if (self.state != GameState.PLAYING) {
        if (self.state == GameState.GAMEOVER_SCREEN || self.state == GameState.VICTORY_SCREEN) {
            self.world.update(dt, &events);
        }
        return;
    }

    self.world.update(dt, &events);

    if (events.ate_fruit || events.ate_bonus) {
        self.audio.play_eat();
        if (self.world.score > self.high_score) {
            self.high_score = self.world.score;
            storage::save_high_score(self.selected_mode, self.high_score);
        }
    }

    if (events.crashed) {
        self.audio.stop_music();
        self.audio.play_game_over();
        if (self.world.score > self.high_score) {
            self.high_score = self.world.score;
            storage::save_high_score(self.selected_mode, self.high_score);
        }
        self.state = GameState.GAMEOVER_SCREEN;
    } else if (events.won) {
        self.audio.stop_music();
        if (self.world.score > self.high_score) {
            self.high_score = self.world.score;
            storage::save_high_score(self.selected_mode, self.high_score);
        }
        self.state = GameState.VICTORY_SCREEN;
    }
}

fn void SnakeGame.draw(&self) {
    self.renderer.draw(&self.world, self.state, self.selected_mode, self.high_score, self.audio.muted);
}

fn bool SnakeGame.should_close(&self) {
    return self.exit_requested || rl::window_should_close();
}

fn void main() @winmain {
    SnakeGame game;
    game.init();
    defer game.deinit();

    while (!game.should_close()) {
        game.handle_events();
        game.update(rl::get_frame_time());
        game.draw();
    }
}
