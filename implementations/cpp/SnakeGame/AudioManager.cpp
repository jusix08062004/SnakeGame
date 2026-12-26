#include "AudioManager.h"
#include "EmbeddedRes.h"
#include "Resource.h"

namespace snake {

AudioManager::AudioManager() {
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

    SetMasterVolume(1.0f);
}

AudioManager::~AudioManager() {
    UnloadSound(eatSound_);
    UnloadSound(gameOverSound_);
    UnloadMusicStream(bgMusic_);
    CloseAudioDevice();
}

void AudioManager::Update() {
    UpdateMusicStream(bgMusic_);
}

void AudioManager::StartMusic() {
    hasPlayedGameOver_ = false;
    StopMusicStream(bgMusic_);
    PlayMusicStream(bgMusic_);
}

void AudioManager::PauseMusic() {
    PauseMusicStream(bgMusic_);
}

void AudioManager::ResumeMusic() {
    ResumeMusicStream(bgMusic_);
}

void AudioManager::StopMusic() {
    StopMusicStream(bgMusic_);
}

void AudioManager::PlayEat() {
    PlaySound(eatSound_);
}

void AudioManager::PlayGameOver() {
    if (!hasPlayedGameOver_) {
        PlaySound(gameOverSound_);
        hasPlayedGameOver_ = true;
    }
}

void AudioManager::ToggleMute() {
    muted_ = !muted_;
    SetMasterVolume(muted_ ? 0.0f : 1.0f);
}

} // namespace snake
