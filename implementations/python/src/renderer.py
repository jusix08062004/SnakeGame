import math
from pathlib import Path
import pyray as pr

from .types import (
    BOARD_SIZE,
    BONUS_LIFETIME_SEC,
    CELL_SIZE,
    GAME_HEIGHT,
    GAME_WIDTH,
    GRID_COLS,
    GRID_ROWS,
    HUD_HEIGHT,
    Direction,
    GameMode,
    GameState,
)
from .world import SnakeWorld


def _draw_centered(text: str, y: int, font_size: int, color: object) -> None:
    tw = pr.measure_text(text, font_size)
    pr.draw_text(text, (BOARD_SIZE - tw) // 2, y, font_size, color)


class Renderer:
    def __init__(self, res_dir: Path) -> None:
        self.sprite_sheet = pr.load_texture(str(res_dir / "snake_body.png"))
        pr.set_texture_filter(
            self.sprite_sheet, pr.TextureFilter.TEXTURE_FILTER_BILINEAR
        )

        self.canvas = pr.load_render_texture(GAME_WIDTH, GAME_HEIGHT)
        pr.set_texture_filter(
            self.canvas.texture, pr.TextureFilter.TEXTURE_FILTER_BILINEAR
        )

        self.menu_bg_tex = pr.load_render_texture(GAME_WIDTH, GAME_HEIGHT)
        pr.begin_texture_mode(self.menu_bg_tex)
        for y in range(0, GAME_HEIGHT, 4):
            g = 18 + (y * 34) // GAME_HEIGHT
            pr.draw_rectangle(0, y, GAME_WIDTH, 4, pr.Color(10, g, 18, 255))
        pr.end_texture_mode()

        self.board_bg_tex = pr.load_render_texture(BOARD_SIZE, BOARD_SIZE)
        pr.begin_texture_mode(self.board_bg_tex)
        pr.clear_background(pr.Color(38, 114, 56, 255))
        light = pr.Color(46, 132, 66, 255)
        for row in range(GRID_ROWS):
            for col in range(GRID_COLS):
                if (row + col) % 2 != 0:
                    pr.draw_rectangle(
                        col * CELL_SIZE, row * CELL_SIZE, CELL_SIZE, CELL_SIZE, light
                    )
        pr.end_texture_mode()

        stride = self.sprite_sheet.width / 3.0
        pad = stride * (8.0 / 144.0)
        tile = stride - 2.0 * pad
        r_at = lambda cx, cy: pr.Rectangle(cx * stride + pad, cy * stride + pad, tile, tile)

        self.head_source = r_at(0.0, 0.0)
        self.body_corner_tl = r_at(1.0, 0.0)
        self.body_corner_tr = r_at(2.0, 0.0)
        self.head_dead_source = r_at(0.0, 1.0)
        self.body_corner_bl = r_at(1.0, 1.0)
        self.body_corner_br = r_at(2.0, 1.0)
        self.fruit_source = r_at(0.0, 2.0)
        self.body_tail_source = r_at(1.0, 2.0)
        self.body_straight_source = r_at(2.0, 2.0)

    def close(self) -> None:
        pr.unload_render_texture(self.menu_bg_tex)
        pr.unload_render_texture(self.board_bg_tex)
        pr.unload_render_texture(self.canvas)
        pr.unload_texture(self.sprite_sheet)

    def _draw_menu(
        self, menu_mode: GameMode, high_score: int, muted: bool, elapsed: float
    ) -> None:
        pr.draw_texture_rec(
            self.menu_bg_tex.texture,
            pr.Rectangle(0.0, 0.0, float(GAME_WIDTH), -float(GAME_HEIGHT)),
            pr.Vector2(0.0, 0.0),
            pr.WHITE,
        )

        bob = math.sin(elapsed * 2.5) * 4.0
        pr.draw_texture_pro(
            self.sprite_sheet,
            self.head_source,
            pr.Rectangle(BOARD_SIZE * 0.5 - 36.0, 95.0 + bob, 72.0, 72.0),
            pr.Vector2(0.0, 0.0),
            0.0,
            pr.WHITE,
        )

        _draw_centered("PYTHON SNAKE GAME", 190, 36, pr.GREEN)

        pulse = int(190.0 + 65.0 * math.sin(elapsed * 4.0))
        _draw_centered("Press [ENTER] to Start", 265, 22, pr.Color(245, 245, 245, pulse))

        if menu_mode == GameMode.WRAP:
            _draw_centered("[TAB] Mode: WRAP (No Walls)", 320, 20, pr.SKYBLUE)
        else:
            _draw_centered("[TAB] Mode: WALLS (Classic)", 320, 20, pr.ORANGE)

        _draw_centered(f"HIGH SCORE: {high_score:04d}", 375, 22, pr.GOLD)
        _draw_centered(
            "v1.2.0  |  by JusiX (@jusix08062004)",
            430,
            17,
            pr.Color(135, 195, 150, 255),
        )
        _draw_centered(
            "WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute",
            540,
            16,
            pr.LIGHTGRAY,
        )
        aud_str = "MUTED" if muted else "ON"
        _draw_centered(
            f"[F11] Fullscreen   |   Audio: {aud_str}   |   [ESC] Exit",
            575,
            15,
            pr.GRAY,
        )

    def _draw_board_and_world(
        self, w: SnakeWorld, state: GameState, high_score: int, muted: bool
    ) -> None:
        shake_x = 0.0
        shake_y = 0.0
        if w.shake_timer > 0.0:
            mag = (w.shake_timer / 0.28) * 6.0
            shake_x = math.sin(w.elapsed_time * 75.0) * mag
            shake_y = math.cos(w.elapsed_time * 63.0) * mag

        pr.draw_texture_rec(
            self.board_bg_tex.texture,
            pr.Rectangle(0.0, 0.0, float(BOARD_SIZE), -float(BOARD_SIZE)),
            pr.Vector2(shake_x, shake_y),
            pr.WHITE,
        )

        if w.mode == GameMode.WALLS:
            pr.draw_rectangle_lines_ex(
                pr.Rectangle(shake_x, shake_y, float(BOARD_SIZE), float(BOARD_SIZE)),
                4.0,
                pr.Color(220, 75, 55, 220),
            )

        cell_f = float(CELL_SIZE)
        fruit_pulse = 1.0 + 0.06 * math.sin(w.elapsed_time * 5.0)
        fruit_size = cell_f * fruit_pulse
        pr.draw_texture_pro(
            self.sprite_sheet,
            self.fruit_source,
            pr.Rectangle(
                (w.fruit.x + 0.5) * cell_f + shake_x,
                (w.fruit.y + 0.5) * cell_f + shake_y,
                fruit_size,
                fruit_size,
            ),
            pr.Vector2(fruit_size * 0.5, fruit_size * 0.5),
            0.0,
            pr.WHITE,
        )

        if w.bonus_active:
            b_pulse = 1.05 + 0.10 * math.sin(w.elapsed_time * 9.0)
            b_size = cell_f * b_pulse
            alpha = (
                0.45 + 0.55 * math.sin(w.bonus_timer * 14.0)
                if w.bonus_timer < 2.0
                else 1.0
            )
            cx = (w.bonus_fruit.x + 0.5) * cell_f + shake_x
            cy = (w.bonus_fruit.y + 0.5) * cell_f + shake_y

            pr.draw_circle(int(cx), int(cy), cell_f * 0.55, pr.fade(pr.GOLD, 0.28 * alpha))
            pr.draw_texture_pro(
                self.sprite_sheet,
                self.fruit_source,
                pr.Rectangle(cx, cy, b_size, b_size),
                pr.Vector2(b_size * 0.5, b_size * 0.5),
                0.0,
                pr.fade(pr.GOLD, alpha),
            )

            ratio = max(0.0, min(1.0, w.bonus_timer / BONUS_LIFETIME_SEC))
            pr.draw_rectangle(
                w.bonus_fruit.x * CELL_SIZE + 3 + int(shake_x),
                w.bonus_fruit.y * CELL_SIZE + CELL_SIZE - 4 + int(shake_y),
                int((CELL_SIZE - 6) * ratio),
                3,
                pr.GOLD,
            )

        tail_len = len(w.tail)
        origin = pr.Vector2(cell_f * 0.5, cell_f * 0.5)
        for i, seg in enumerate(w.tail):
            dest_rec = pr.Rectangle(
                (seg.x + 0.5) * cell_f + shake_x,
                (seg.y + 0.5) * cell_f + shake_y,
                cell_f,
                cell_f,
            )
            current_dir = seg.dir
            next_dir = current_dir if i == tail_len - 1 else w.tail[i + 1].dir
            current_source = self.body_straight_source
            rotation = 0.0

            if i == tail_len - 1:
                current_source = self.body_tail_source
                if current_dir == Direction.DOWN:
                    rotation = 180.0
                elif current_dir == Direction.LEFT:
                    rotation = 270.0
                elif current_dir == Direction.RIGHT:
                    rotation = 90.0
            elif current_dir == next_dir:
                if current_dir in (Direction.LEFT, Direction.RIGHT):
                    rotation = 90.0
            else:
                if (next_dir == Direction.UP and current_dir == Direction.RIGHT) or (
                    next_dir == Direction.LEFT and current_dir == Direction.DOWN
                ):
                    current_source = self.body_corner_tl
                elif (next_dir == Direction.UP and current_dir == Direction.LEFT) or (
                    next_dir == Direction.RIGHT and current_dir == Direction.DOWN
                ):
                    current_source = self.body_corner_tr
                elif (next_dir == Direction.DOWN and current_dir == Direction.RIGHT) or (
                    next_dir == Direction.LEFT and current_dir == Direction.UP
                ):
                    current_source = self.body_corner_bl
                elif (next_dir == Direction.DOWN and current_dir == Direction.LEFT) or (
                    next_dir == Direction.RIGHT and current_dir == Direction.UP
                ):
                    current_source = self.body_corner_br

            pr.draw_texture_pro(
                self.sprite_sheet, current_source, dest_rec, origin, rotation, pr.WHITE
            )

        head_angle = 0.0
        if w.head.dir == Direction.RIGHT:
            head_angle = 90.0
        elif w.head.dir == Direction.DOWN:
            head_angle = 180.0
        elif w.head.dir == Direction.LEFT:
            head_angle = 270.0

        dest_head = pr.Rectangle(
            (w.head.x + 0.5) * cell_f + shake_x,
            (w.head.y + 0.5) * cell_f + shake_y,
            cell_f,
            cell_f,
        )
        head_src = (
            self.head_dead_source if state == GameState.GAMEOVER else self.head_source
        )
        pr.draw_texture_pro(
            self.sprite_sheet,
            head_src,
            dest_head,
            origin,
            head_angle + 180.0,
            pr.WHITE,
        )

        for p in w.particles:
            a = max(0.0, min(1.0, p.life / p.max_life))
            pr.draw_circle(
                int(p.x + shake_x),
                int(p.y + shake_y),
                p.radius * a,
                pr.Color(p.r, p.g, p.b, int(255 * a)),
            )

        for ft in w.popups:
            a = max(0.0, min(1.0, ft.life / ft.max_life))
            base_col = pr.GOLD if ft.is_bonus else pr.RAYWHITE
            col = pr.Color(base_col[0], base_col[1], base_col[2], int(255 * a))
            txt = f"+{ft.points}"
            tw = pr.measure_text(txt, 18)
            pr.draw_text(
                txt,
                int(ft.x - tw * 0.5 + shake_x),
                int(ft.y + shake_y),
                18,
                col,
            )

        pr.draw_rectangle(
            0, BOARD_SIZE, GAME_WIDTH, HUD_HEIGHT, pr.Color(14, 18, 22, 255)
        )
        pr.draw_line(
            0, BOARD_SIZE, GAME_WIDTH, BOARD_SIZE, pr.Color(45, 70, 55, 255)
        )

        pr.draw_text(f"SCORE: {w.score:04d}", 14, BOARD_SIZE + 10, 20, pr.RAYWHITE)
        pr.draw_text(
            f"SPD: {w.speed_percent()}%", 170, BOARD_SIZE + 10, 20, pr.GREEN
        )
        pr.draw_text(f"BEST: {high_score:04d}", 290, BOARD_SIZE + 10, 20, pr.GOLD)

        if w.mode == GameMode.WRAP:
            pr.draw_text("WRAP", 445, BOARD_SIZE + 11, 18, pr.SKYBLUE)
        else:
            pr.draw_text("WALL", 445, BOARD_SIZE + 11, 18, pr.ORANGE)

        pr.draw_text(
            "[MUTE]" if muted else "[SND]",
            512,
            BOARD_SIZE + 11,
            18,
            pr.RED if muted else pr.LIGHTGRAY,
        )

    def _draw_overlay(self, state: GameState, score: int, high_score: int) -> None:
        pr.draw_rectangle(0, 0, BOARD_SIZE, BOARD_SIZE, pr.fade(pr.BLACK, 0.65))
        cy = BOARD_SIZE // 2

        if state == GameState.PAUSED:
            _draw_centered("PAUSED", cy - 50, 38, pr.RAYWHITE)
            _draw_centered("[ENTER / P / SPACE] Resume", cy + 10, 20, pr.LIGHTGRAY)
            _draw_centered("[M] Main Menu", cy + 42, 20, pr.GRAY)
            return

        is_win = state == GameState.VICTORY
        _draw_centered(
            "YOU WIN!" if is_win else "GAME OVER",
            cy - 65,
            40,
            pr.GOLD if is_win else pr.RED,
        )
        _draw_centered(
            f"SCORE: {score}   |   BEST: {high_score}", cy - 10, 22, pr.RAYWHITE
        )
        _draw_centered("[ENTER] Play Again", cy + 35, 20, pr.GREEN)
        _draw_centered("[M / ESC] Main Menu", cy + 68, 20, pr.LIGHTGRAY)

    def draw(
        self,
        w: SnakeWorld,
        state: GameState,
        menu_mode: GameMode,
        high_score: int,
        muted: bool,
    ) -> None:
        pr.begin_texture_mode(self.canvas)
        pr.clear_background(pr.DARKGRAY)
        if state == GameState.MENU:
            self._draw_menu(menu_mode, high_score, muted, w.elapsed_time)
        else:
            self._draw_board_and_world(w, state, high_score, muted)
            if state in (GameState.PAUSED, GameState.GAMEOVER, GameState.VICTORY):
                self._draw_overlay(state, w.score, high_score)
        pr.end_texture_mode()

        pr.begin_drawing()
        pr.clear_background(pr.BLACK)

        sw = float(pr.get_screen_width())
        sh = float(pr.get_screen_height())
        gw = float(GAME_WIDTH)
        gh = float(GAME_HEIGHT)
        scale = min(sw / gw, sh / gh)
        dest_w = gw * scale
        dest_h = gh * scale
        offset_x = (sw - dest_w) * 0.5
        offset_y = (sh - dest_h) * 0.5

        src = pr.Rectangle(
            0.0,
            0.0,
            float(self.canvas.texture.width),
            -float(self.canvas.texture.height),
        )
        dest = pr.Rectangle(offset_x, offset_y, dest_w, dest_h)
        pr.draw_texture_pro(
            self.canvas.texture, src, dest, pr.Vector2(0.0, 0.0), 0.0, pr.WHITE
        )
        pr.end_drawing()
