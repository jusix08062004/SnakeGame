from pathlib import Path
import pyray as pr


class AudioManager:
    def __init__(self, res_dir: Path) -> None:
        self.res_dir = res_dir
        self.initialized = False
        self.muted = False
        self.eat_sound = None
        self.gameover_sound = None
        self.bg_music = None

    def _ensure_initialized(self) -> None:
        if self.initialized:
            return
        self.initialized = True
        pr.init_audio_device()
        self.eat_sound = pr.load_sound(str(self.res_dir / "eat.wav"))
        self.gameover_sound = pr.load_sound(str(self.res_dir / "gameover.wav"))
        self.bg_music = pr.load_music_stream(str(self.res_dir / "background.mp3"))

    def update(self) -> None:
        if self.initialized and not self.muted and self.bg_music is not None:
            pr.update_music_stream(self.bg_music)

    def play_eat(self) -> None:
        self._ensure_initialized()
        if not self.muted and self.eat_sound is not None:
            pr.play_sound(self.eat_sound)

    def play_gameover(self) -> None:
        self._ensure_initialized()
        if not self.muted and self.gameover_sound is not None:
            pr.play_sound(self.gameover_sound)

    def start_music(self) -> None:
        self._ensure_initialized()
        if not self.muted and self.bg_music is not None:
            pr.stop_music_stream(self.bg_music)
            pr.play_music_stream(self.bg_music)

    def pause_music(self) -> None:
        if self.initialized and self.bg_music is not None:
            pr.pause_music_stream(self.bg_music)

    def resume_music(self) -> None:
        if self.initialized and not self.muted and self.bg_music is not None:
            pr.resume_music_stream(self.bg_music)

    def stop_music(self) -> None:
        if self.initialized and self.bg_music is not None:
            pr.stop_music_stream(self.bg_music)

    def toggle_mute(self) -> None:
        self.muted = not self.muted
        if self.initialized and self.bg_music is not None:
            if self.muted:
                pr.pause_music_stream(self.bg_music)
            else:
                pr.resume_music_stream(self.bg_music)

    def close(self) -> None:
        if not self.initialized:
            return
        if self.bg_music is not None:
            pr.unload_music_stream(self.bg_music)
        if self.eat_sound is not None:
            pr.unload_sound(self.eat_sound)
        if self.gameover_sound is not None:
            pr.unload_sound(self.gameover_sound)
        pr.close_audio_device()
        self.initialized = False
