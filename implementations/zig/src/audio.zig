const rl = @import("raylib.zig");

const assets = @import("../assets.zig");
const EAT_WAV = assets.eat_wav;
const GAMEOVER_WAV = assets.gameover_wav;
const BG_MP3 = assets.background_mp3;

pub const AudioManager = struct {
    eat_sound: rl.Sound = .{},
    game_over_sound: rl.Sound = .{},
    bg_music: rl.Music = .{},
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

        rl.InitAudioDevice();

        const eat_wave = rl.LoadWaveFromMemory(".wav", EAT_WAV.ptr, @intCast(EAT_WAV.len));
        self.eat_sound = rl.LoadSoundFromWave(eat_wave);
        rl.UnloadWave(eat_wave);

        const go_wave = rl.LoadWaveFromMemory(".wav", GAMEOVER_WAV.ptr, @intCast(GAMEOVER_WAV.len));
        self.game_over_sound = rl.LoadSoundFromWave(go_wave);
        rl.UnloadWave(go_wave);

        self.bg_music = rl.LoadMusicStreamFromMemory(".mp3", BG_MP3.ptr, @intCast(BG_MP3.len));
        self.bg_music.looping = true;

        rl.SetMasterVolume(if (self.muted) 0.0 else 1.0);
    }

    pub fn deinit(self: *AudioManager) void {
        if (!self.initialized) return;
        rl.UnloadSound(self.eat_sound);
        rl.UnloadSound(self.game_over_sound);
        rl.UnloadMusicStream(self.bg_music);
        rl.CloseAudioDevice();
    }

    pub fn update(self: *AudioManager) void {
        if (self.initialized and self.music_playing) {
            rl.UpdateMusicStream(self.bg_music);
        }
    }

    pub fn startMusic(self: *AudioManager) void {
        self.ensureInitialized();
        self.has_played_game_over = false;
        rl.StopMusicStream(self.bg_music);
        rl.PlayMusicStream(self.bg_music);
        self.music_playing = true;
    }

    pub fn pauseMusic(self: *AudioManager) void {
        if (!self.initialized) return;
        rl.PauseMusicStream(self.bg_music);
        self.music_playing = false;
    }

    pub fn resumeMusic(self: *AudioManager) void {
        if (!self.initialized) return;
        rl.ResumeMusicStream(self.bg_music);
        self.music_playing = true;
    }

    pub fn stopMusic(self: *AudioManager) void {
        if (!self.initialized) return;
        rl.StopMusicStream(self.bg_music);
        self.music_playing = false;
    }

    pub fn playEat(self: *AudioManager) void {
        if (self.initialized) rl.PlaySound(self.eat_sound);
    }

    pub fn playGameOver(self: *AudioManager) void {
        if (!self.initialized or self.has_played_game_over) return;
        rl.PlaySound(self.game_over_sound);
        self.has_played_game_over = true;
    }

    pub fn toggleMute(self: *AudioManager) void {
        self.muted = !self.muted;
        if (self.initialized) rl.SetMasterVolume(if (self.muted) 0.0 else 1.0);
    }
};
