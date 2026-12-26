#pragma once
#include <raylib.h>

namespace snake {

/// Manages embedded audio resources, music playback, and mute state via RAII.
class AudioManager {
public:
    AudioManager();
    ~AudioManager();

    AudioManager(const AudioManager&) = delete;
    AudioManager& operator=(const AudioManager&) = delete;

    void Update();
    void StartMusic();
    void PauseMusic();
    void ResumeMusic();
    void StopMusic();

    void PlayEat();
    void PlayGameOver();

    void ToggleMute();
    bool IsMuted() const { return muted_; }

private:
    Sound eatSound_{};
    Sound gameOverSound_{};
    Music bgMusic_{};
    bool hasPlayedGameOver_ = false;
    bool muted_ = false;
};

} // namespace snake
