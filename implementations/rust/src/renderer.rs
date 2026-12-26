use raylib::prelude::*;

use crate::types::{
    Direction, GameMode, GameState, BOARD_SIZE, BONUS_LIFETIME_SEC, CELL_SIZE, GAME_HEIGHT,
    GAME_WIDTH, GRID_COLS, GRID_ROWS, HUD_HEIGHT,
};
use crate::world::SnakeWorld;

const SPRITE_SHEET_DATA: &[u8] = include_bytes!("../resources/snake_body.png");

pub struct RenderAssets {
    menu_bg_tex: RenderTexture2D,
    board_bg_tex: RenderTexture2D,
    sprite_sheet: Texture2D,
    head_source: Rectangle,
    head_dead_source: Rectangle,
    body_straight_source: Rectangle,
    body_tail_source: Rectangle,
    fruit_source: Rectangle,
    body_corner_tl: Rectangle,
    body_corner_tr: Rectangle,
    body_corner_bl: Rectangle,
    body_corner_br: Rectangle,
}

pub struct Renderer {
    canvas: RenderTexture2D,
    assets: RenderAssets,
}

impl Renderer {
    pub fn new(rl: &mut RaylibHandle, thread: &RaylibThread) -> Self {
        let img = Image::load_image_from_mem(".png", SPRITE_SHEET_DATA).expect("sprite_body.png load failed");
        let sprite_sheet = rl
            .load_texture_from_image(thread, &img)
            .expect("sprite texture upload failed");
        sprite_sheet.set_texture_filter(thread, TextureFilter::TEXTURE_FILTER_BILINEAR);

        let canvas = rl
            .load_render_texture(thread, GAME_WIDTH as u32, GAME_HEIGHT as u32)
            .expect("canvas rt failed");
        canvas.set_texture_filter(thread, TextureFilter::TEXTURE_FILTER_BILINEAR);

        let mut menu_bg_tex = rl
            .load_render_texture(thread, GAME_WIDTH as u32, GAME_HEIGHT as u32)
            .expect("menu rt failed");
        {
            let mut d = rl.begin_texture_mode(thread, &mut menu_bg_tex);
            let mut y = 0;
            while y < GAME_HEIGHT {
                let g = (18 + (y * 34) / GAME_HEIGHT) as u8;
                d.draw_rectangle(0, y, GAME_WIDTH, 4, Color::new(10, g, 18, 255));
                y += 4;
            }
        }

        let mut board_bg_tex = rl
            .load_render_texture(thread, BOARD_SIZE as u32, BOARD_SIZE as u32)
            .expect("board rt failed");
        {
            let mut d = rl.begin_texture_mode(thread, &mut board_bg_tex);
            d.clear_background(Color::new(38, 114, 56, 255));
            let light = Color::new(46, 132, 66, 255);
            for row in 0..GRID_ROWS {
                for col in 0..GRID_COLS {
                    if (row + col) % 2 != 0 {
                        d.draw_rectangle(col * CELL_SIZE, row * CELL_SIZE, CELL_SIZE, CELL_SIZE, light);
                    }
                }
            }
        }

        let stride = sprite_sheet.width as f32 / 3.0;
        let pad = stride * (8.0 / 144.0);
        let tile = stride - 2.0 * pad;
        let r_at = |cx: f32, cy: f32| Rectangle::new(cx * stride + pad, cy * stride + pad, tile, tile);

        Self {
            canvas,
            assets: RenderAssets {
                menu_bg_tex,
                board_bg_tex,
                sprite_sheet,
                head_source: r_at(0.0, 0.0),
                body_corner_tl: r_at(1.0, 0.0),
                body_corner_tr: r_at(2.0, 0.0),
                head_dead_source: r_at(0.0, 1.0),
                body_corner_bl: r_at(1.0, 1.0),
                body_corner_br: r_at(2.0, 1.0),
                fruit_source: r_at(0.0, 2.0),
                body_tail_source: r_at(1.0, 2.0),
                body_straight_source: r_at(2.0, 2.0),
            },
        }
    }
}

impl RenderAssets {

    fn draw_centered(d: &mut RaylibTextureMode<'_, RaylibDrawHandle<'_>>, text: &str, y: i32, font_size: i32, col: Color) {
        let tw = d.measure_text(text, font_size);
        d.draw_text(text, (BOARD_SIZE - tw) / 2, y, font_size, col);
    }

    fn draw_menu(&self, d: &mut RaylibTextureMode<'_, RaylibDrawHandle<'_>>, mode: GameMode, high_score: i32, muted: bool, time: f32) {
        d.draw_texture_rec(
            self.menu_bg_tex.texture(),
            Rectangle::new(0.0, 0.0, GAME_WIDTH as f32, -(GAME_HEIGHT as f32)),
            Vector2::zero(),
            Color::WHITE,
        );

        let bob = (time * 2.5).sin() * 4.0;
        d.draw_texture_pro(
            &self.sprite_sheet,
            self.head_source,
            Rectangle::new(BOARD_SIZE as f32 * 0.5 - 36.0, 95.0 + bob, 72.0, 72.0),
            Vector2::zero(),
            0.0,
            Color::WHITE,
        );

        Self::draw_centered(d, "RUST SNAKE GAME", 190, 38, Color::GREEN);

        let pulse = (190.0 + 65.0 * (time * 4.0).sin()) as u8;
        Self::draw_centered(d, "Press [ENTER] to Start", 265, 22, Color::new(245, 245, 245, pulse));

        let (mode_text, mode_col) = match mode {
            GameMode::Wrap => ("[TAB] Mode: WRAP (No Walls)", Color::SKYBLUE),
            GameMode::Walls => ("[TAB] Mode: WALLS (Classic)", Color::ORANGE),
        };
        Self::draw_centered(d, mode_text, 320, 20, mode_col);

        Self::draw_centered(d, &format!("HIGH SCORE: {:04}", high_score), 375, 22, Color::GOLD);
        Self::draw_centered(d, "v1.2.0  |  by JusiX (@jusix08062004)", 430, 17, Color::new(135, 195, 150, 255));
        Self::draw_centered(d, "WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute", 540, 16, Color::LIGHTGRAY);

        let aud_str = if muted { "MUTED" } else { "ON" };
        Self::draw_centered(d, &format!("[F11] Fullscreen   |   Audio: {}   |   [ESC] Exit", aud_str), 575, 15, Color::GRAY);
    }

    fn draw_board_and_world(&self, d: &mut RaylibTextureMode<'_, RaylibDrawHandle<'_>>, w: &SnakeWorld, state: GameState, high_score: i32, muted: bool) {
        let (shake_x, shake_y) = if w.shake_timer > 0.0 {
            let mag = (w.shake_timer / 0.28) * 6.0;
            ((w.elapsed_time * 75.0).sin() * mag, (w.elapsed_time * 63.0).cos() * mag)
        } else {
            (0.0, 0.0)
        };

        d.draw_texture_rec(
            self.board_bg_tex.texture(),
            Rectangle::new(0.0, 0.0, BOARD_SIZE as f32, -(BOARD_SIZE as f32)),
            Vector2::new(shake_x, shake_y),
            Color::WHITE,
        );

        if w.mode == GameMode::Walls {
            d.draw_rectangle_lines_ex(
                Rectangle::new(shake_x, shake_y, BOARD_SIZE as f32, BOARD_SIZE as f32),
                4.0,
                Color::new(220, 75, 55, 220),
            );
        }

        let cell_f = CELL_SIZE as f32;
        let fruit_pulse = 1.0 + 0.06 * (w.elapsed_time * 5.0).sin();
        let fruit_size = cell_f * fruit_pulse;
        d.draw_texture_pro(
            &self.sprite_sheet,
            self.fruit_source,
            Rectangle::new(
                (w.fruit.x as f32 + 0.5) * cell_f + shake_x,
                (w.fruit.y as f32 + 0.5) * cell_f + shake_y,
                fruit_size,
                fruit_size,
            ),
            Vector2::new(fruit_size * 0.5, fruit_size * 0.5),
            0.0,
            Color::WHITE,
        );

        if w.bonus_active {
            let b_pulse = 1.05 + 0.10 * (w.elapsed_time * 9.0).sin();
            let b_size = cell_f * b_pulse;
            let alpha = if w.bonus_timer < 2.0 {
                0.45 + 0.55 * (w.bonus_timer * 14.0).sin()
            } else {
                1.0
            };
            let cx = (w.bonus_fruit.x as f32 + 0.5) * cell_f + shake_x;
            let cy = (w.bonus_fruit.y as f32 + 0.5) * cell_f + shake_y;

            d.draw_circle(cx as i32, cy as i32, cell_f * 0.55, Color::GOLD.alpha(0.28 * alpha));
            d.draw_texture_pro(
                &self.sprite_sheet,
                self.fruit_source,
                Rectangle::new(cx, cy, b_size, b_size),
                Vector2::new(b_size * 0.5, b_size * 0.5),
                0.0,
                Color::GOLD.alpha(alpha),
            );

            let ratio = (w.bonus_timer / BONUS_LIFETIME_SEC).clamp(0.0, 1.0);
            d.draw_rectangle(
                w.bonus_fruit.x * CELL_SIZE + 3 + shake_x as i32,
                w.bonus_fruit.y * CELL_SIZE + CELL_SIZE - 4 + shake_y as i32,
                ((CELL_SIZE - 6) as f32 * ratio) as i32,
                3,
                Color::GOLD,
            );
        }

        let tail_len = w.tail.len();
        for i in 0..tail_len {
            let seg = w.tail[i];
            let dest_rec = Rectangle::new(
                (seg.x as f32 + 0.5) * cell_f + shake_x,
                (seg.y as f32 + 0.5) * cell_f + shake_y,
                cell_f,
                cell_f,
            );
            let origin = Vector2::new(cell_f * 0.5, cell_f * 0.5);
            let current_dir = seg.dir;
            let next_dir = if i == tail_len - 1 { current_dir } else { w.tail[i + 1].dir };
            let mut current_source = self.body_straight_source;
            let mut rotation = 0.0;

            if i == tail_len - 1 {
                current_source = self.body_tail_source;
                rotation = match current_dir {
                    Direction::Down => 180.0,
                    Direction::Left => 270.0,
                    Direction::Right => 90.0,
                    _ => 0.0,
                };
            } else if current_dir == next_dir {
                if current_dir == Direction::Left || current_dir == Direction::Right {
                    rotation = 90.0;
                }
            } else {
                current_source = match (next_dir, current_dir) {
                    (Direction::Up, Direction::Right) | (Direction::Left, Direction::Down) => self.body_corner_tl,
                    (Direction::Up, Direction::Left) | (Direction::Right, Direction::Down) => self.body_corner_tr,
                    (Direction::Down, Direction::Right) | (Direction::Left, Direction::Up) => self.body_corner_bl,
                    (Direction::Down, Direction::Left) | (Direction::Right, Direction::Up) => self.body_corner_br,
                    _ => self.body_straight_source,
                };
            }

            d.draw_texture_pro(&self.sprite_sheet, current_source, dest_rec, origin, rotation, Color::WHITE);
        }

        let head_angle = match w.head.dir {
            Direction::Right => 90.0,
            Direction::Down => 180.0,
            Direction::Left => 270.0,
            _ => 0.0,
        };
        let dest_head = Rectangle::new(
            (w.head.x as f32 + 0.5) * cell_f + shake_x,
            (w.head.y as f32 + 0.5) * cell_f + shake_y,
            cell_f,
            cell_f,
        );
        let head_src = if state == GameState::GameOver {
            self.head_dead_source
        } else {
            self.head_source
        };
        d.draw_texture_pro(
            &self.sprite_sheet,
            head_src,
            dest_head,
            Vector2::new(cell_f * 0.5, cell_f * 0.5),
            head_angle + 180.0,
            Color::WHITE,
        );

        for p in &w.particles {
            let a = (p.life / p.max_life).clamp(0.0, 1.0);
            d.draw_circle(
                (p.x + shake_x) as i32,
                (p.y + shake_y) as i32,
                p.radius * a,
                Color::new(p.r, p.g, p.b, (255.0 * a) as u8),
            );
        }

        for ft in &w.popups {
            let a = (ft.life / ft.max_life).clamp(0.0, 1.0);
            let mut col = if ft.is_bonus { Color::GOLD } else { Color::RAYWHITE };
            col.a = (255.0 * a) as u8;
            let txt = format!("+{}", ft.points);
            let tw = d.measure_text(&txt, 18);
            d.draw_text(
                &txt,
                (ft.x - tw as f32 * 0.5 + shake_x) as i32,
                (ft.y + shake_y) as i32,
                18,
                col,
            );
        }

        d.draw_rectangle(0, BOARD_SIZE, GAME_WIDTH, HUD_HEIGHT, Color::new(14, 18, 22, 255));
        d.draw_line(0, BOARD_SIZE, GAME_WIDTH, BOARD_SIZE, Color::new(45, 70, 55, 255));

        d.draw_text(&format!("SCORE: {:04}", w.score), 14, BOARD_SIZE + 10, 20, Color::RAYWHITE);
        d.draw_text(&format!("SPD: {}%", w.speed_percent()), 170, BOARD_SIZE + 10, 20, Color::GREEN);
        d.draw_text(&format!("BEST: {:04}", high_score), 290, BOARD_SIZE + 10, 20, Color::GOLD);

        let (badge, badge_col) = match w.mode {
            GameMode::Wrap => ("WRAP", Color::SKYBLUE),
            GameMode::Walls => ("WALL", Color::ORANGE),
        };
        d.draw_text(badge, 445, BOARD_SIZE + 11, 18, badge_col);
        d.draw_text(
            if muted { "[MUTE]" } else { "[SND]" },
            512,
            BOARD_SIZE + 11,
            18,
            if muted { Color::RED } else { Color::LIGHTGRAY },
        );
    }

    fn draw_overlay(&self, d: &mut RaylibTextureMode<'_, RaylibDrawHandle<'_>>, state: GameState, score: i32, high_score: i32) {
        d.draw_rectangle(0, 0, BOARD_SIZE, BOARD_SIZE, Color::BLACK.alpha(0.65));
        let cy = BOARD_SIZE / 2;

        if state == GameState::Paused {
            Self::draw_centered(d, "PAUSED", cy - 50, 38, Color::RAYWHITE);
            Self::draw_centered(d, "[ENTER / P / SPACE] Resume", cy + 10, 20, Color::LIGHTGRAY);
            Self::draw_centered(d, "[M] Main Menu", cy + 42, 20, Color::GRAY);
            return;
        }

        let is_win = state == GameState::Victory;
        Self::draw_centered(
            d,
            if is_win { "YOU WIN!" } else { "GAME OVER" },
            cy - 65,
            40,
            if is_win { Color::GOLD } else { Color::RED },
        );
        Self::draw_centered(d, &format!("SCORE: {}   |   BEST: {}", score, high_score), cy - 10, 22, Color::RAYWHITE);
        Self::draw_centered(d, "[ENTER] Play Again", cy + 35, 20, Color::GREEN);
        Self::draw_centered(d, "[M / ESC] Main Menu", cy + 68, 20, Color::LIGHTGRAY);
    }
}

impl Renderer {
    pub fn draw(&mut self, rl: &mut RaylibHandle, thread: &RaylibThread, w: &SnakeWorld, state: GameState, menu_mode: GameMode, high_score: i32, muted: bool) {
        let sw = rl.get_screen_width() as f32;
        let sh = rl.get_screen_height() as f32;
        let mut d = rl.begin_drawing(thread);
        {
            let mut td = d.begin_texture_mode(thread, &mut self.canvas);
            td.clear_background(Color::DARKGRAY);
            if state == GameState::Menu {
                self.assets.draw_menu(&mut td, menu_mode, high_score, muted, w.elapsed_time);
            } else {
                self.assets.draw_board_and_world(&mut td, w, state, high_score, muted);
                if matches!(state, GameState::Paused | GameState::GameOver | GameState::Victory) {
                    self.assets.draw_overlay(&mut td, state, w.score, high_score);
                }
            }
        }

        d.clear_background(Color::BLACK);
        let gw = GAME_WIDTH as f32;
        let gh = GAME_HEIGHT as f32;
        let scale = (sw / gw).min(sh / gh);
        let dest_w = gw * scale;
        let dest_h = gh * scale;
        let offset_x = (sw - dest_w) * 0.5;
        let offset_y = (sh - dest_h) * 0.5;

        let tex = self.canvas.texture();
        d.draw_texture_pro(
            tex,
            Rectangle::new(0.0, 0.0, tex.width as f32, -(tex.height as f32)),
            Rectangle::new(offset_x, offset_y, dest_w, dest_h),
            Vector2::zero(),
            0.0,
            Color::WHITE,
        );
    }
}
