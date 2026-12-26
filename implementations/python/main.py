from pathlib import Path
import pyray as pr

from src.audio import AudioManager
from src.renderer import Renderer
from src.storage import load_high_score, save_high_score
from src.types import GAME_HEIGHT, GAME_WIDTH, Direction, GameMode, GameState
from src.world import SnakeWorld


def run() -> None:
    base_dir = Path(__file__).resolve().parent
    res_dir = base_dir / "resources"

    pr.set_config_flags(
        pr.ConfigFlags.FLAG_VSYNC_HINT | pr.ConfigFlags.FLAG_WINDOW_RESIZABLE
    )
    pr.init_window(GAME_WIDTH, GAME_HEIGHT, "Python Snake Game")
    pr.set_target_fps(60)
    pr.set_exit_key(pr.KeyboardKey.KEY_NULL)

    icon = pr.load_image(str(res_dir / "snake.png"))
    pr.set_window_icon(icon)
    pr.unload_image(icon)

    state = GameState.MENU
    selected_mode = GameMode.WRAP
    high_score = load_high_score(base_dir, selected_mode)
    exit_requested = False

    audio = AudioManager(res_dir)
    renderer = Renderer(res_dir)
    world = SnakeWorld()

    try:
        while not exit_requested and not pr.window_should_close():
            if pr.is_key_pressed(pr.KeyboardKey.KEY_F11):
                pr.toggle_borderless_windowed()
            if pr.is_key_pressed(pr.KeyboardKey.KEY_V):
                audio.toggle_mute()

            if state == GameState.MENU:
                if pr.is_key_pressed(pr.KeyboardKey.KEY_TAB):
                    selected_mode = (
                        GameMode.WALLS
                        if selected_mode == GameMode.WRAP
                        else GameMode.WRAP
                    )
                    high_score = load_high_score(base_dir, selected_mode)
                if pr.is_key_pressed(pr.KeyboardKey.KEY_ENTER) or pr.is_key_pressed(
                    pr.KeyboardKey.KEY_SPACE
                ):
                    high_score = load_high_score(base_dir, selected_mode)
                    world.reset(selected_mode)
                    audio.start_music()
                    state = GameState.PLAYING
                if pr.is_key_pressed(pr.KeyboardKey.KEY_ESCAPE):
                    exit_requested = True
            elif state == GameState.PLAYING:
                if pr.is_key_pressed(pr.KeyboardKey.KEY_ESCAPE) or pr.is_key_pressed(
                    pr.KeyboardKey.KEY_P
                ):
                    state = GameState.PAUSED
                    audio.pause_music()
                else:
                    if pr.is_key_pressed(pr.KeyboardKey.KEY_A) or pr.is_key_pressed(
                        pr.KeyboardKey.KEY_LEFT
                    ):
                        world.queue_direction(Direction.LEFT)
                    if pr.is_key_pressed(pr.KeyboardKey.KEY_D) or pr.is_key_pressed(
                        pr.KeyboardKey.KEY_RIGHT
                    ):
                        world.queue_direction(Direction.RIGHT)
                    if pr.is_key_pressed(pr.KeyboardKey.KEY_W) or pr.is_key_pressed(
                        pr.KeyboardKey.KEY_UP
                    ):
                        world.queue_direction(Direction.UP)
                    if pr.is_key_pressed(pr.KeyboardKey.KEY_S) or pr.is_key_pressed(
                        pr.KeyboardKey.KEY_DOWN
                    ):
                        world.queue_direction(Direction.DOWN)
            elif state == GameState.PAUSED:
                if (
                    pr.is_key_pressed(pr.KeyboardKey.KEY_ESCAPE)
                    or pr.is_key_pressed(pr.KeyboardKey.KEY_P)
                    or pr.is_key_pressed(pr.KeyboardKey.KEY_ENTER)
                    or pr.is_key_pressed(pr.KeyboardKey.KEY_SPACE)
                ):
                    state = GameState.PLAYING
                    audio.resume_music()
                elif pr.is_key_pressed(pr.KeyboardKey.KEY_M):
                    audio.stop_music()
                    state = GameState.MENU
            elif state in (GameState.GAMEOVER, GameState.VICTORY):
                if pr.is_key_pressed(pr.KeyboardKey.KEY_ENTER):
                    high_score = load_high_score(base_dir, selected_mode)
                    world.reset(selected_mode)
                    audio.start_music()
                    state = GameState.PLAYING
                elif pr.is_key_pressed(pr.KeyboardKey.KEY_M) or pr.is_key_pressed(
                    pr.KeyboardKey.KEY_ESCAPE
                ):
                    audio.stop_music()
                    state = GameState.MENU

            audio.update()
            dt = pr.get_frame_time()

            if state == GameState.PLAYING:
                ev = world.update(dt, True)
                if ev.ate_fruit or ev.ate_bonus:
                    audio.play_eat()
                    if world.score > high_score:
                        high_score = world.score
                        save_high_score(base_dir, selected_mode, high_score)
                if ev.crashed:
                    audio.stop_music()
                    audio.play_gameover()
                    if world.score > high_score:
                        high_score = world.score
                        save_high_score(base_dir, selected_mode, high_score)
                    state = GameState.GAMEOVER
                elif ev.won:
                    audio.stop_music()
                    if world.score > high_score:
                        high_score = world.score
                        save_high_score(base_dir, selected_mode, high_score)
                    state = GameState.VICTORY
            elif state in (GameState.MENU, GameState.GAMEOVER, GameState.VICTORY):
                world.update(dt, False)

            renderer.draw(world, state, selected_mode, high_score, audio.muted)
    finally:
        renderer.close()
        audio.close()
        pr.close_window()


if __name__ == "__main__":
    run()
