module snake::renderer;
import snake::types;
import snake::world;
import raylib;
import std::math;

const char[*] SPRITE_SHEET_DATA = $embed("../resources/snake_body.png");

struct Renderer {
    RenderTexture2D canvas;
    RenderTexture2D menu_bg_tex;
    RenderTexture2D board_bg_tex;
    Texture2D sprite_sheet;
    Rectangle head_source;
    Rectangle head_dead_source;
    Rectangle body_straight_source;
    Rectangle body_tail_source;
    Rectangle fruit_source;
    Rectangle body_corner_tl;
    Rectangle body_corner_tr;
    Rectangle body_corner_bl;
    Rectangle body_corner_br;
}

fn void Renderer.init(&self) {
    Image body_img = raylib::load_image_from_memory(".png", &SPRITE_SHEET_DATA[0], SPRITE_SHEET_DATA.len);
    self.sprite_sheet = raylib::load_texture_from_image(body_img);
    raylib::set_texture_filter(self.sprite_sheet, raylib::TEXTURE_FILTER_BILINEAR);
    raylib::unload_image(body_img);

    self.canvas = raylib::load_render_texture(types::GAME_WIDTH, types::GAME_HEIGHT);
    raylib::set_texture_filter(self.canvas.texture, raylib::TEXTURE_FILTER_BILINEAR);

    self.menu_bg_tex = raylib::load_render_texture(types::GAME_WIDTH, types::GAME_HEIGHT);
    raylib::begin_texture_mode(self.menu_bg_tex);
    for (int y = 0; y < types::GAME_HEIGHT; y += 4) {
        char g = (char)(18 + y * 34 / types::GAME_HEIGHT);
        raylib::draw_rectangle(0, y, types::GAME_WIDTH, 4, { 10, g, 18, 255 });
    }
    raylib::end_texture_mode();

    self.board_bg_tex = raylib::load_render_texture(types::BOARD_SIZE, types::BOARD_SIZE);
    raylib::begin_texture_mode(self.board_bg_tex);
    raylib::clear_background({ 38, 114, 56, 255 });
    Color light = { 46, 132, 66, 255 };
    for (int row = 0; row < types::CELL_COUNT; row++) {
        for (int col = 0; col < types::CELL_COUNT; col++) {
            if ((row + col) % 2 != 0) {
                raylib::draw_rectangle(col * types::CELL_SIZE, row * types::CELL_SIZE, types::CELL_SIZE, types::CELL_SIZE, light);
            }
        }
    }
    raylib::end_texture_mode();

    float stride = (float)self.sprite_sheet.width / 3.0f;
    float pad = stride * (8.0f / 144.0f);
    float tile = stride - 2.0f * pad;
    self.head_source          = { 0.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    self.body_corner_tl       = { 1.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    self.body_corner_tr       = { 2.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    self.head_dead_source     = { 0.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    self.body_corner_bl       = { 1.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    self.body_corner_br       = { 2.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    self.fruit_source         = { 0.0f * stride + pad, 2.0f * stride + pad, tile, tile };
    self.body_tail_source     = { 1.0f * stride + pad, 2.0f * stride + pad, tile, tile };
    self.body_straight_source = { 2.0f * stride + pad, 2.0f * stride + pad, tile, tile };
}

fn void Renderer.deinit(&self) {
    raylib::unload_render_texture(self.menu_bg_tex);
    raylib::unload_render_texture(self.board_bg_tex);
    raylib::unload_render_texture(self.canvas);
    raylib::unload_texture(self.sprite_sheet);
}

fn void Renderer.draw(&self, SnakeWorld* world, GameState state, GameMode menu_mode, int high_score, bool muted) => @pool() {
    raylib::begin_texture_mode(self.canvas);
    raylib::clear_background(raylib::DARKGRAY);

    if (state == GameState.MENU) {
        self.draw_menu(menu_mode, high_score, muted, world.elapsed_time);
    } else {
        self.draw_board_and_world(world, state, high_score, muted);
        if (state == GameState.PAUSED || state == GameState.GAMEOVER_SCREEN || state == GameState.VICTORY_SCREEN) {
            self.draw_overlay(state, world.score, high_score);
        }
    }

    raylib::end_texture_mode();

    raylib::begin_drawing();
    raylib::clear_background(raylib::BLACK);

    float scale_x = (float)raylib::get_screen_width() / (float)types::GAME_WIDTH;
    float scale_y = (float)raylib::get_screen_height() / (float)types::GAME_HEIGHT;
    float scale = (scale_x < scale_y) ? scale_x : scale_y;
    float dest_w = (float)types::GAME_WIDTH * scale;
    float dest_h = (float)types::GAME_HEIGHT * scale;
    float offset_x = ((float)raylib::get_screen_width() - dest_w) * 0.5f;
    float offset_y = ((float)raylib::get_screen_height() - dest_h) * 0.5f;

    Rectangle src = { 0.0f, 0.0f, (float)self.canvas.texture.width, -(float)self.canvas.texture.height };
    Rectangle dest = { offset_x, offset_y, dest_w, dest_h };
    raylib::draw_texture_pro(self.canvas.texture, src, dest, { 0.0f, 0.0f }, 0.0f, raylib::WHITE);

    raylib::end_drawing();
}

fn void Renderer.draw_menu(&self, GameMode menu_mode, int high_score, bool muted, float time) {
    raylib::draw_texture_rec(self.menu_bg_tex.texture, { 0.0f, 0.0f, (float)types::GAME_WIDTH, -(float)types::GAME_HEIGHT }, { 0.0f, 0.0f }, raylib::WHITE);

    float bob = math::sin(time * 2.5f) * 4.0f;
    Rectangle deco_dst = { (float)types::BOARD_SIZE * 0.5f - 36.0f, 95.0f + bob, 72.0f, 72.0f };
    raylib::draw_texture_pro(self.sprite_sheet, self.head_source, deco_dst, { 0.0f, 0.0f }, 0.0f, raylib::WHITE);

    ZString title = "C3 SNAKE GAME";
    raylib::draw_text(title, (types::BOARD_SIZE - raylib::measure_text(title, 38)) / 2, 190, 38, raylib::GREEN);

    ZString start_prompt = "Press [ENTER] to Start";
    char pulse = (char)(190.0f + 65.0f * math::sin(time * 4.0f));
    raylib::draw_text(start_prompt, (types::BOARD_SIZE - raylib::measure_text(start_prompt, 22)) / 2, 265, 22, { 245, 245, 245, pulse });

    ZString mode_text = (menu_mode == GameMode.WRAP)
        ? "[TAB] Mode: WRAP (No Walls)"
        : "[TAB] Mode: WALLS (Classic)";
    Color mode_color = (menu_mode == GameMode.WRAP) ? raylib::SKYBLUE : raylib::ORANGE;
    raylib::draw_text(mode_text, (types::BOARD_SIZE - raylib::measure_text(mode_text, 20)) / 2, 320, 20, mode_color);

    ZString hs_text = string::tformat_zstr("HIGH SCORE: %04d", high_score);
    raylib::draw_text(hs_text, (types::BOARD_SIZE - raylib::measure_text(hs_text, 22)) / 2, 375, 22, raylib::GOLD);

    ZString author_text = "v1.0  |  by JusiX (@jusix08062004)";
    raylib::draw_text(author_text, (types::BOARD_SIZE - raylib::measure_text(author_text, 17)) / 2, 430, 17, { 135, 195, 150, 255 });

    ZString controls = "WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute";
    raylib::draw_text(controls, (types::BOARD_SIZE - raylib::measure_text(controls, 16)) / 2, 540, 16, raylib::LIGHTGRAY);

    ZString footer = string::tformat_zstr("[F11] Fullscreen   |   Audio: %s   |   [ESC] Exit", muted ? "MUTED" : "ON");
    raylib::draw_text(footer, (types::BOARD_SIZE - raylib::measure_text(footer, 15)) / 2, 575, 15, raylib::GRAY);
}

fn void Renderer.draw_board_and_world(&self, SnakeWorld* world, GameState state, int high_score, bool muted) {
    float shake_x = 0.0f;
    float shake_y = 0.0f;
    if (world.shake_timer > 0.0f) {
        float mag = (world.shake_timer / 0.28f) * 6.0f;
        shake_x = math::sin(world.elapsed_time * 75.0f) * mag;
        shake_y = math::cos(world.elapsed_time * 63.0f) * mag;
    }

    raylib::draw_texture_rec(self.board_bg_tex.texture, { 0.0f, 0.0f, (float)types::BOARD_SIZE, -(float)types::BOARD_SIZE }, { shake_x, shake_y }, raylib::WHITE);

    if (world.mode == GameMode.WALLS) {
        raylib::draw_rectangle_lines_ex({ shake_x, shake_y, (float)types::BOARD_SIZE, (float)types::BOARD_SIZE }, 4.0f, { 220, 75, 55, 220 });
    }

    float fruit_pulse = 1.0f + 0.06f * math::sin(world.elapsed_time * 5.0f);
    float fruit_size = (float)types::CELL_SIZE * fruit_pulse;
    Rectangle dest_fruit = {
        (float)(world.fruit.x * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_x,
        (float)(world.fruit.y * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_y,
        fruit_size,
        fruit_size
    };
    raylib::draw_texture_pro(self.sprite_sheet, self.fruit_source, dest_fruit, { fruit_size * 0.5f, fruit_size * 0.5f }, 0.0f, raylib::WHITE);

    if (world.bonus_active) {
        float b_pulse = 1.05f + 0.10f * math::sin(world.elapsed_time * 9.0f);
        float b_size = (float)types::CELL_SIZE * b_pulse;
        float alpha = (world.bonus_timer < 2.0f) ? (0.45f + 0.55f * math::sin(world.bonus_timer * 14.0f)) : 1.0f;
        float cx = (float)(world.bonus_fruit.x * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_x;
        float cy = (float)(world.bonus_fruit.y * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_y;

        raylib::draw_circle((int)cx, (int)cy, (float)types::CELL_SIZE * 0.55f, raylib::fade(raylib::GOLD, 0.28f * alpha));
        raylib::draw_texture_pro(self.sprite_sheet, self.fruit_source, { cx, cy, b_size, b_size }, { b_size * 0.5f, b_size * 0.5f }, 0.0f, raylib::fade(raylib::GOLD, alpha));

        float ratio = world.bonus_timer / types::BONUS_LIFETIME_SEC;
        if (ratio < 0.0f) ratio = 0.0f;
        if (ratio > 1.0f) ratio = 1.0f;
        raylib::draw_rectangle(
            world.bonus_fruit.x * types::CELL_SIZE + 3 + (int)shake_x,
            world.bonus_fruit.y * types::CELL_SIZE + types::CELL_SIZE - 4 + (int)shake_y,
            (int)((float)(types::CELL_SIZE - 6) * ratio),
            3,
            raylib::GOLD);
    }

    for (int i = 0; i < world.tail_len; i++) {
        Rectangle dest_rec = {
            (float)(world.tail[i].x * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_x,
            (float)(world.tail[i].y * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_y,
            (float)types::CELL_SIZE,
            (float)types::CELL_SIZE
        };
        Vector2 origin = { (float)types::CELL_SIZE * 0.5f, (float)types::CELL_SIZE * 0.5f };

        Direction current_dir = world.tail[i].dir;
        Direction next_dir = (i == world.tail_len - 1) ? world.tail[i].dir : world.tail[i + 1].dir;
        Rectangle current_source = self.body_straight_source;
        float rotation = 0.0f;

        if (i == world.tail_len - 1) {
            current_source = self.body_tail_source;
            switch (current_dir) {
                case Direction.UP:    rotation = 0.0f;
                case Direction.DOWN:  rotation = 180.0f;
                case Direction.LEFT:  rotation = 270.0f;
                case Direction.RIGHT: rotation = 90.0f;
                default:              rotation = 0.0f;
            }
        } else if (current_dir == next_dir) {
            if (current_dir == Direction.LEFT || current_dir == Direction.RIGHT) rotation = 90.0f;
        } else {
            if ((next_dir == Direction.UP && current_dir == Direction.RIGHT) || (next_dir == Direction.LEFT && current_dir == Direction.DOWN)) {
                current_source = self.body_corner_tl;
            } else if ((next_dir == Direction.UP && current_dir == Direction.LEFT) || (next_dir == Direction.RIGHT && current_dir == Direction.DOWN)) {
                current_source = self.body_corner_tr;
            } else if ((next_dir == Direction.DOWN && current_dir == Direction.RIGHT) || (next_dir == Direction.LEFT && current_dir == Direction.UP)) {
                current_source = self.body_corner_bl;
            } else if ((next_dir == Direction.DOWN && current_dir == Direction.LEFT) || (next_dir == Direction.RIGHT && current_dir == Direction.UP)) {
                current_source = self.body_corner_br;
            }
        }

        raylib::draw_texture_pro(self.sprite_sheet, current_source, dest_rec, origin, rotation, raylib::WHITE);
    }

    float head_angle = 0.0f;
    switch (world.head.dir) {
        case Direction.UP:    head_angle = 0.0f;
        case Direction.RIGHT: head_angle = 90.0f;
        case Direction.DOWN:  head_angle = 180.0f;
        case Direction.LEFT:  head_angle = 270.0f;
        default:              head_angle = 0.0f;
    }
    Rectangle dest_head = {
        (float)(world.head.x * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_x,
        (float)(world.head.y * types::CELL_SIZE) + (float)types::CELL_SIZE * 0.5f + shake_y,
        (float)types::CELL_SIZE,
        (float)types::CELL_SIZE
    };
    Vector2 head_origin = { (float)types::CELL_SIZE * 0.5f, (float)types::CELL_SIZE * 0.5f };
    Rectangle current_head_src = (state == GameState.GAMEOVER_SCREEN) ? self.head_dead_source : self.head_source;
    raylib::draw_texture_pro(self.sprite_sheet, current_head_src, dest_head, head_origin, head_angle + 180.0f, raylib::WHITE);

    for (int i = 0; i < world.particle_count; i++) {
        Particle p = world.particles[i];
        float a = p.life / p.max_life;
        if (a < 0.0f) a = 0.0f;
        if (a > 1.0f) a = 1.0f;
        raylib::draw_circle((int)(p.x + shake_x), (int)(p.y + shake_y), p.radius * a, { p.r, p.g, p.b, (char)(255.0f * a) });
    }

    for (int i = 0; i < world.popup_count; i++) {
        FloatingText ft = world.popups[i];
        float a = ft.life / ft.max_life;
        if (a < 0.0f) a = 0.0f;
        if (a > 1.0f) a = 1.0f;
        Color c = ft.is_bonus ? raylib::GOLD : raylib::RAYWHITE;
        c.a = (char)(255.0f * a);
        ZString txt = string::tformat_zstr("+%d", ft.points);
        int tw = raylib::measure_text(txt, 18);
        raylib::draw_text(txt, (int)(ft.x - (float)tw * 0.5f + shake_x), (int)(ft.y + shake_y), 18, c);
    }

    raylib::draw_rectangle(0, types::BOARD_SIZE, types::GAME_WIDTH, types::HUD_HEIGHT, { 14, 18, 22, 255 });
    raylib::draw_line(0, types::BOARD_SIZE, types::GAME_WIDTH, types::BOARD_SIZE, { 45, 70, 55, 255 });
    raylib::draw_text(string::tformat_zstr("SCORE: %04d", world.score), 14, types::BOARD_SIZE + 10, 20, raylib::RAYWHITE);
    raylib::draw_text(string::tformat_zstr("SPD: %d%%", (int)world.speed_percent()), 170, types::BOARD_SIZE + 10, 20, raylib::GREEN);
    raylib::draw_text(string::tformat_zstr("BEST: %04d", high_score), 290, types::BOARD_SIZE + 10, 20, raylib::GOLD);

    ZString mode_badge = (world.mode == GameMode.WRAP) ? "WRAP" : "WALL";
    raylib::draw_text(mode_badge, 445, types::BOARD_SIZE + 11, 18, (world.mode == GameMode.WRAP) ? raylib::SKYBLUE : raylib::ORANGE);
    raylib::draw_text(muted ? "[MUTE]" : "[SND]", 512, types::BOARD_SIZE + 11, 18, muted ? raylib::RED : raylib::LIGHTGRAY);
}

fn void Renderer.draw_overlay(&self, GameState state, int score, int high_score) {
    raylib::draw_rectangle(0, 0, types::BOARD_SIZE, types::BOARD_SIZE, raylib::fade(raylib::BLACK, 0.65f));

    if (state == GameState.PAUSED) {
        ZString title = "PAUSED";
        raylib::draw_text(title, (types::BOARD_SIZE - raylib::measure_text(title, 38)) / 2, types::BOARD_SIZE / 2 - 50, 38, raylib::RAYWHITE);
        ZString sub1 = "[ENTER / P / SPACE] Resume";
        raylib::draw_text(sub1, (types::BOARD_SIZE - raylib::measure_text(sub1, 20)) / 2, types::BOARD_SIZE / 2 + 10, 20, raylib::LIGHTGRAY);
        ZString sub2 = "[M] Main Menu";
        raylib::draw_text(sub2, (types::BOARD_SIZE - raylib::measure_text(sub2, 20)) / 2, types::BOARD_SIZE / 2 + 42, 20, raylib::GRAY);
        return;
    }

    bool is_win = (state == GameState.VICTORY_SCREEN);
    ZString end_title = is_win ? "YOU WIN!" : "GAME OVER";
    Color title_color = is_win ? raylib::GOLD : raylib::RED;
    raylib::draw_text(end_title, (types::BOARD_SIZE - raylib::measure_text(end_title, 40)) / 2, types::BOARD_SIZE / 2 - 65, 40, title_color);

    ZString sc_text = string::tformat_zstr("SCORE: %d   |   BEST: %d", score, high_score);
    raylib::draw_text(sc_text, (types::BOARD_SIZE - raylib::measure_text(sc_text, 22)) / 2, types::BOARD_SIZE / 2 - 10, 22, raylib::RAYWHITE);

    ZString p1 = "[ENTER] Play Again";
    raylib::draw_text(p1, (types::BOARD_SIZE - raylib::measure_text(p1, 20)) / 2, types::BOARD_SIZE / 2 + 35, 20, raylib::GREEN);
    ZString p2 = "[M / ESC] Main Menu";
    raylib::draw_text(p2, (types::BOARD_SIZE - raylib::measure_text(p2, 20)) / 2, types::BOARD_SIZE / 2 + 68, 20, raylib::LIGHTGRAY);
}
