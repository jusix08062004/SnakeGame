#include "AudioManager.h"
#include "EmbeddedRes.h"
#include "Resource.h"

namespace snake {

void AudioManager::EnsureInitialized() {
    if (initialized_) return;
    initialized_ = true;

    InitAudioDevice();

    DWORD sz = 0;
    const unsigned char* buf = nullptr;

    buf = GetEmbeddedResource(IDR_EAT_WAV, &sz);
    if (buf && sz > 0) {
        Wave eatWave = LoadWaveFromMemory(".wav", buf, static_cast<int>(sz));
        eatSound_ = LoadSoundFromWave(eatWave);
        UnloadWave(eatWave);
    }

    buf = GetEmbeddedResource(IDR_GAMEOVER_WAV, &sz);
    if (buf && sz > 0) {
        Wave goWave = LoadWaveFromMemory(".wav", buf, static_cast<int>(sz));
        gameOverSound_ = LoadSoundFromWave(goWave);
        UnloadWave(goWave);
    }

    buf = GetEmbeddedResource(IDR_BG_MP3, &sz);
    if (buf && sz > 0) {
        bgMusic_ = LoadMusicStreamFromMemory(".mp3", buf, static_cast<int>(sz));
        bgMusic_.looping = true;
    }

    SetMasterVolume(muted_ ? 0.0f : 1.0f);
}

AudioManager::~AudioManager() {
    if (!initialized_) return;
    UnloadSound(eatSound_);
    UnloadSound(gameOverSound_);
    UnloadMusicStream(bgMusic_);
    CloseAudioDevice();
}

void AudioManager::Update() {
    if (initialized_ && musicPlaying_) {
        UpdateMusicStream(bgMusic_);
    }
}

void AudioManager::StartMusic() {
    EnsureInitialized();
    hasPlayedGameOver_ = false;
    StopMusicStream(bgMusic_);
    PlayMusicStream(bgMusic_);
    musicPlaying_ = true;
}

void AudioManager::PauseMusic() {
    if (!initialized_) return;
    PauseMusicStream(bgMusic_);
    musicPlaying_ = false;
}

void AudioManager::ResumeMusic() {
    if (!initialized_) return;
    ResumeMusicStream(bgMusic_);
    musicPlaying_ = true;
}

void AudioManager::StopMusic() {
    if (!initialized_) return;
    StopMusicStream(bgMusic_);
    musicPlaying_ = false;
}

void AudioManager::PlayEat() {
    if (!initialized_) return;
    PlaySound(eatSound_);
}

void AudioManager::PlayGameOver() {
    if (!initialized_) return;
    if (!hasPlayedGameOver_) {
        PlaySound(gameOverSound_);
        hasPlayedGameOver_ = true;
    }
}

void AudioManager::ToggleMute() {
    muted_ = !muted_;
    if (initialized_) {
        SetMasterVolume(muted_ ? 0.0f : 1.0f);
    }
}

} // namespace snake
