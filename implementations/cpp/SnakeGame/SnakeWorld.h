#pragma once
#include "Config.h"
#include <array>
#include <random>
#include <vector>

namespace snake {

/// Pure game simulation: snake movement, 2-slot input queue, food, particles, and collisions.
class SnakeWorld {
public:
    SnakeWorld();

    void Reset(GameMode mode);
    void QueueDirection(Direction next);
    void Update(float dt, StepEvents& events);

    const SnakeSegment& Head() const { return head_; }
    const std::vector<SnakeSegment>& Tail() const { return tail_; }
    const FoodPoint& Fruit() const { return fruit_; }
    const FoodPoint& BonusFruit() const { return bonusFruit_; }
    bool IsBonusActive() const { return bonusActive_; }
    float BonusTimer() const { return bonusTimer_; }
    int Score() const { return score_; }
    GameMode Mode() const { return mode_; }
    Direction CurrentDir() const { return dir_; }
    bool IsGameOver() const { return gameOver_; }
    bool IsVictory() const { return victory_; }
    float MoveInterval() const;
    float SpeedPercent() const;
    float ShakeTimer() const { return shakeTimer_; }
    float ElapsedTime() const { return elapsedTime_; }

    const std::vector<Particle>& Particles() const { return particles_; }
    const std::vector<FloatingText>& Popups() const { return popups_; }

private:
    bool IsOpposite(Direction a, Direction b);
    bool SpawnPointOnFreeCell(FoodPoint& outPoint, const FoodPoint* excludeExtra);
    void SpawnBurst(int cellX, int cellY, unsigned char r, unsigned char g, unsigned char b, int count);
    void SpawnPopup(int cellX, int cellY, int points, bool isBonus);

    std::mt19937 rng_;
    GameMode mode_ = GameMode::WRAP;

    SnakeSegment head_{};
    std::vector<SnakeSegment> tail_;
    FoodPoint fruit_{};
    FoodPoint bonusFruit_{};
    bool bonusActive_ = false;
    float bonusTimer_ = 0.0f;
    float bonusSpawnTimer_ = 0.0f;

    Direction dir_ = Direction::STOP;
    std::array<Direction, 2> inputQueue_{};
    int inputCount_ = 0;

    int score_ = 0;
    bool gameOver_ = false;
    bool victory_ = false;
    float moveTimer_ = 0.0f;
    float shakeTimer_ = 0.0f;
    float elapsedTime_ = 0.0f;

    std::vector<Particle> particles_;
    std::vector<FloatingText> popups_;
};

} // namespace snake
