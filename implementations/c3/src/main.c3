module snake::app;
import snake::types;
import snake::world;
import snake::storage;
import snake::audio;
import snake::renderer;
import raylib;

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
    raylib::set_config_flags(raylib::FLAG_VSYNC_HINT | raylib::FLAG_WINDOW_RESIZABLE);
    raylib::init_window(types::GAME_WIDTH, types::GAME_HEIGHT, "C3 Snake Game");
    raylib::set_target_fps(60);
    raylib::set_exit_key(raylib::KEY_NULL);

    Image icon = raylib::load_image_from_memory(".png", &ICON_PNG_DATA[0], ICON_PNG_DATA.len);
    raylib::set_window_icon(icon);
    raylib::unload_image(icon);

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
    raylib::close_window();
}

fn void SnakeGame.start_new_run(&self) {
    self.high_score = storage::load_high_score(self.selected_mode);
    self.world.reset(self.selected_mode);
    self.audio.start_music();
    self.state = GameState.PLAYING;
}

fn void SnakeGame.handle_events(&self) {
    if (raylib::is_key_pressed(raylib::KEY_F11)) raylib::toggle_borderless_windowed();
    if (raylib::is_key_pressed(raylib::KEY_V)) self.audio.toggle_mute();

    if (self.state == GameState.MENU) {
        if (raylib::is_key_pressed(raylib::KEY_TAB)) {
            self.selected_mode = (self.selected_mode == GameMode.WRAP) ? GameMode.WALLS : GameMode.WRAP;
            self.high_score = storage::load_high_score(self.selected_mode);
        }
        if (raylib::is_key_pressed(raylib::KEY_ENTER) || raylib::is_key_pressed(raylib::KEY_SPACE)) {
            self.start_new_run();
        }
        if (raylib::is_key_pressed(raylib::KEY_ESCAPE)) {
            self.exit_requested = true;
        }
    } else if (self.state == GameState.PLAYING) {
        if (raylib::is_key_pressed(raylib::KEY_ESCAPE) || raylib::is_key_pressed(raylib::KEY_P)) {
            self.state = GameState.PAUSED;
            self.audio.pause_music();
            return;
        }
        if (raylib::is_key_pressed(raylib::KEY_A) || raylib::is_key_pressed(raylib::KEY_LEFT))  self.world.queue_direction(Direction.LEFT);
        if (raylib::is_key_pressed(raylib::KEY_D) || raylib::is_key_pressed(raylib::KEY_RIGHT)) self.world.queue_direction(Direction.RIGHT);
        if (raylib::is_key_pressed(raylib::KEY_W) || raylib::is_key_pressed(raylib::KEY_UP))    self.world.queue_direction(Direction.UP);
        if (raylib::is_key_pressed(raylib::KEY_S) || raylib::is_key_pressed(raylib::KEY_DOWN))  self.world.queue_direction(Direction.DOWN);
    } else if (self.state == GameState.PAUSED) {
        if (raylib::is_key_pressed(raylib::KEY_ESCAPE) || raylib::is_key_pressed(raylib::KEY_P) ||
            raylib::is_key_pressed(raylib::KEY_ENTER) || raylib::is_key_pressed(raylib::KEY_SPACE)) {
            self.state = GameState.PLAYING;
            self.audio.resume_music();
        } else if (raylib::is_key_pressed(raylib::KEY_M)) {
            self.audio.stop_music();
            self.state = GameState.MENU;
        }
    } else if (self.state == GameState.GAMEOVER_SCREEN || self.state == GameState.VICTORY_SCREEN) {
        if (raylib::is_key_pressed(raylib::KEY_ENTER)) {
            self.start_new_run();
        } else if (raylib::is_key_pressed(raylib::KEY_M) || raylib::is_key_pressed(raylib::KEY_ESCAPE)) {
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
    return self.exit_requested || raylib::window_should_close();
}

fn void main() @winmain {
    SnakeGame game;
    game.init();
    defer game.deinit();

    while (!game.should_close()) {
        game.handle_events();
        game.update(raylib::get_frame_time());
        game.draw();
    }
}
