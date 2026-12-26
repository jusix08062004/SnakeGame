#pragma once
#include "Config.h"
#include "AudioManager.h"
#include "Renderer.h"
#include "SnakeWorld.h"
#include <memory>

namespace snake {

/// Application orchestrator: owns window lifecycle, subsystems, and state transitions.
class SnakeGame {
public:
    SnakeGame();
    ~SnakeGame();

    SnakeGame(const SnakeGame&) = delete;
    SnakeGame& operator=(const SnakeGame&) = delete;

    void HandleEvents();
    void Update(float deltaTime);
    void Draw();
    bool ShouldClose() const;

private:
    void StartNewRun();

    GameState state_ = GameState::MENU;
    GameMode selectedMode_ = GameMode::WRAP;
    int highScore_ = 0;
    bool exitRequested_ = false;

    std::unique_ptr<AudioManager> audio_;
    std::unique_ptr<Renderer> renderer_;
    SnakeWorld world_;
};

} // namespace snake
