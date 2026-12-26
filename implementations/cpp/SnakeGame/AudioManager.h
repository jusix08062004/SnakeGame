#pragma once
#include <raylib.h>

namespace snake {

/// Manages embedded audio resources with lazy initialization so startup is instantaneous.
class AudioManager {
public:
    AudioManager() = default;
    ~AudioManager();

    AudioManager(const AudioManager&) = delete;
    AudioManager& operator=(const AudioManager&) = delete;

    void EnsureInitialized();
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
    bool initialized_ = false;
    bool musicPlaying_ = false;
    bool hasPlayedGameOver_ = false;
    bool muted_ = false;
};

} // namespace snake
