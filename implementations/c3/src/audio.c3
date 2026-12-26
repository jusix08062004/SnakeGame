module snake::audio;
import raylib55::rl;

const char[*] EAT_WAV_DATA = $embed("../resources/eat.wav");
const char[*] GAMEOVER_WAV_DATA = $embed("../resources/gameover.wav");
const char[*] BG_MP3_DATA = $embed("../resources/background.mp3");

struct AudioManager {
    RLSound eat_sound;
    RLSound game_over_sound;
    RLMusic bg_music;
    bool initialized;
    bool music_playing;
    bool has_played_game_over;
    bool muted;
}

fn void AudioManager.init(&self) {
    self.initialized = false;
    self.music_playing = false;
    self.has_played_game_over = false;
    self.muted = false;
}

fn void AudioManager.ensure_initialized(&self) {
    if (self.initialized) return;
    self.initialized = true;

    rl::init_audio_device();

    RLWave eat_wave = rl::load_wave_from_memory(".wav", &EAT_WAV_DATA[0], EAT_WAV_DATA.len);
    self.eat_sound = rl::load_sound_from_wave(eat_wave);
    rl::unload_wave(eat_wave);

    RLWave go_wave = rl::load_wave_from_memory(".wav", &GAMEOVER_WAV_DATA[0], GAMEOVER_WAV_DATA.len);
    self.game_over_sound = rl::load_sound_from_wave(go_wave);
    rl::unload_wave(go_wave);

    self.bg_music = rl::load_music_stream_from_memory(".mp3", &BG_MP3_DATA[0], BG_MP3_DATA.len);
    self.bg_music.looping = true;

    rl::set_master_volume(self.muted ? 0.0f : 1.0f);
}

fn void AudioManager.deinit(&self) {
    if (!self.initialized) return;
    rl::unload_sound(self.eat_sound);
    rl::unload_sound(self.game_over_sound);
    rl::unload_music_stream(self.bg_music);
    rl::close_audio_device();
}

fn void AudioManager.update(&self) {
    if (self.initialized && self.music_playing) {
        rl::update_music_stream(self.bg_music);
    }
}

fn void AudioManager.start_music(&self) {
    self.ensure_initialized();
    self.has_played_game_over = false;
    rl::stop_music_stream(self.bg_music);
    rl::play_music_stream(self.bg_music);
    self.music_playing = true;
}

fn void AudioManager.pause_music(&self) {
    if (!self.initialized) return;
    rl::pause_music_stream(self.bg_music);
    self.music_playing = false;
}

fn void AudioManager.resume_music(&self) {
    if (!self.initialized) return;
    rl::resume_music_stream(self.bg_music);
    self.music_playing = true;
}

fn void AudioManager.stop_music(&self) {
    if (!self.initialized) return;
    rl::stop_music_stream(self.bg_music);
    self.music_playing = false;
}

fn void AudioManager.play_eat(&self) {
    if (self.initialized) rl::play_sound(self.eat_sound);
}

fn void AudioManager.play_game_over(&self) {
    if (!self.initialized || self.has_played_game_over) return;
    rl::play_sound(self.game_over_sound);
    self.has_played_game_over = true;
}

fn void AudioManager.toggle_mute(&self) {
    self.muted = !self.muted;
    if (self.initialized) rl::set_master_volume(self.muted ? 0.0f : 1.0f);
}
