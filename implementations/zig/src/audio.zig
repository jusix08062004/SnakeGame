const rl = @import("../lib/raylib-zig/raylib.zig");

const assets = @import("../assets.zig");
const EAT_WAV = assets.eat_wav;
const GAMEOVER_WAV = assets.gameover_wav;
const BG_MP3 = assets.background_mp3;

pub const AudioManager = struct {
    eat_sound: ?rl.Sound = null,
    game_over_sound: ?rl.Sound = null,
    bg_music: ?rl.Music = null,
    initialized: bool = false,
    music_playing: bool = false,
    has_played_game_over: bool = false,
    muted: bool = false,

    pub fn init() AudioManager {
        return .{};
    }

    fn ensureInitialized(self: *AudioManager) void {
        if (self.initialized) return;
        self.initialized = true;

        rl.initAudioDevice();

        if (rl.loadWaveFromMemory(".wav", EAT_WAV)) |eat_wave| {
            defer rl.unloadWave(eat_wave);
            self.eat_sound = rl.loadSoundFromWave(eat_wave);
        } else |_| {}

        if (rl.loadWaveFromMemory(".wav", GAMEOVER_WAV)) |go_wave| {
            defer rl.unloadWave(go_wave);
            self.game_over_sound = rl.loadSoundFromWave(go_wave);
        } else |_| {}

        if (rl.loadMusicStreamFromMemory(".mp3", BG_MP3)) |m| {
            var music = m;
            music.looping = true;
            self.bg_music = music;
        } else |_| {}

        rl.setMasterVolume(if (self.muted) 0.0 else 1.0);
    }

    pub fn deinit(self: *AudioManager) void {
        if (!self.initialized) return;
        if (self.eat_sound) |s| rl.unloadSound(s);
        if (self.game_over_sound) |s| rl.unloadSound(s);
        if (self.bg_music) |m| rl.unloadMusicStream(m);
        rl.closeAudioDevice();
    }

    pub fn update(self: *AudioManager) void {
        if (self.initialized and self.music_playing) {
            if (self.bg_music) |m| rl.updateMusicStream(m);
        }
    }

    pub fn startMusic(self: *AudioManager) void {
        self.ensureInitialized();
        self.has_played_game_over = false;
        if (self.bg_music) |m| {
            rl.stopMusicStream(m);
            rl.playMusicStream(m);
        }
        self.music_playing = true;
    }

    pub fn pauseMusic(self: *AudioManager) void {
        if (!self.initialized) return;
        if (self.bg_music) |m| rl.pauseMusicStream(m);
        self.music_playing = false;
    }

    pub fn resumeMusic(self: *AudioManager) void {
        if (!self.initialized) return;
        if (self.bg_music) |m| rl.resumeMusicStream(m);
        self.music_playing = true;
    }

    pub fn stopMusic(self: *AudioManager) void {
        if (!self.initialized) return;
        if (self.bg_music) |m| rl.stopMusicStream(m);
        self.music_playing = false;
    }

    pub fn playEat(self: *AudioManager) void {
        if (self.initialized) {
            if (self.eat_sound) |s| rl.playSound(s);
        }
    }

    pub fn playGameOver(self: *AudioManager) void {
        if (!self.initialized or self.has_played_game_over) return;
        if (self.game_over_sound) |s| rl.playSound(s);
        self.has_played_game_over = true;
    }

    pub fn toggleMute(self: *AudioManager) void {
        self.muted = !self.muted;
        if (self.initialized) rl.setMasterVolume(if (self.muted) 0.0 else 1.0);
    }
};
