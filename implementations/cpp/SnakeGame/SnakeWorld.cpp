#include "SnakeWorld.h"
#include <algorithm>
#include <cmath>

namespace snake {

SnakeWorld::SnakeWorld()
    : rng_(std::random_device{}()) {
    Reset(GameMode::WRAP);
}

bool SnakeWorld::IsOpposite(Direction a, Direction b) {
    return (a == Direction::LEFT && b == Direction::RIGHT) ||
           (a == Direction::RIGHT && b == Direction::LEFT) ||
           (a == Direction::UP && b == Direction::DOWN) ||
           (a == Direction::DOWN && b == Direction::UP);
}

void SnakeWorld::Reset(GameMode mode) {
    mode_ = mode;
    gameOver_ = false;
    victory_ = false;
    dir_ = Direction::STOP;
    inputCount_ = 0;
    score_ = 0;
    moveTimer_ = 0.0f;
    shakeTimer_ = 0.0f;
    elapsedTime_ = 0.0f;

    head_ = { CELL_COUNT / 2, CELL_COUNT / 2, Direction::STOP };
    tail_.clear();
    tail_.push_back({ head_.x, head_.y + 1, Direction::UP });

    bonusActive_ = false;
    bonusTimer_ = 0.0f;
    std::uniform_int_distribution<int> delayDist(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC);
    bonusSpawnTimer_ = static_cast<float>(delayDist(rng_));

    particles_.clear();
    popups_.clear();

    if (!SpawnPointOnFreeCell(fruit_, nullptr)) {
        victory_ = true;
    }
}

void SnakeWorld::QueueDirection(Direction next) {
    if (next == Direction::STOP || gameOver_ || victory_) return;
    if (inputCount_ >= static_cast<int>(inputQueue_.size())) return;

    Direction referenceDir = (inputCount_ > 0) ? inputQueue_[inputCount_ - 1] : dir_;

    // Tail starts directly below the head at (head.x, head.y + 1), so disallow DOWN on first move.
    if (referenceDir == Direction::STOP && next == Direction::DOWN) {
        return;
    }
    if (next == referenceDir || IsOpposite(next, referenceDir)) {
        return;
    }
    inputQueue_[inputCount_++] = next;
}

float SnakeWorld::MoveInterval() const {
    return std::max(MIN_MOVE_INTERVAL, BASE_MOVE_INTERVAL - score_ * SPEED_STEP_PER_POINT);
}

float SnakeWorld::SpeedPercent() const {
    float t = 1.0f - (MoveInterval() - MIN_MOVE_INTERVAL) / (BASE_MOVE_INTERVAL - MIN_MOVE_INTERVAL);
    return std::clamp(t * 100.0f, 0.0f, 100.0f);
}

bool SnakeWorld::SpawnPointOnFreeCell(FoodPoint& outPoint, const FoodPoint* excludeExtra) {
    std::vector<FoodPoint> freeCells;
    freeCells.reserve(CELL_COUNT * CELL_COUNT);

    for (int y = 0; y < CELL_COUNT; ++y) {
        for (int x = 0; x < CELL_COUNT; ++x) {
            if (head_.x == x && head_.y == y) continue;
            if (excludeExtra && excludeExtra->x == x && excludeExtra->y == y) continue;

            bool occupied = false;
            for (const auto& seg : tail_) {
                if (seg.x == x && seg.y == y) {
                    occupied = true;
                    break;
                }
            }
            if (!occupied) {
                freeCells.push_back({ x, y });
            }
        }
    }

    if (freeCells.empty()) return false;
    std::uniform_int_distribution<size_t> dist(0, freeCells.size() - 1);
    outPoint = freeCells[dist(rng_)];
    return true;
}

void SnakeWorld::SpawnBurst(int cellX, int cellY, unsigned char r, unsigned char g, unsigned char b, int count) {
    float cx = (cellX + 0.5f) * CELL_SIZE;
    float cy = (cellY + 0.5f) * CELL_SIZE;
    std::uniform_real_distribution<float> angleDist(0.0f, 6.2831853f);
    std::uniform_real_distribution<float> speedDist(45.0f, 145.0f);
    std::uniform_real_distribution<float> lifeDist(0.28f, 0.52f);
    std::uniform_real_distribution<float> radDist(2.2f, 4.5f);

    for (int i = 0; i < count; ++i) {
        float ang = angleDist(rng_);
        float spd = speedDist(rng_);
        float life = lifeDist(rng_);
        particles_.push_back({
            cx, cy,
            std::cos(ang) * spd,
            std::sin(ang) * spd,
            life, life,
            radDist(rng_),
            r, g, b
        });
    }
}

void SnakeWorld::SpawnPopup(int cellX, int cellY, int points, bool isBonus) {
    popups_.push_back({
        (cellX + 0.5f) * CELL_SIZE,
        static_cast<float>(cellY) * CELL_SIZE,
        0.75f,
        0.75f,
        points,
        isBonus
    });
}

void SnakeWorld::Update(float dt, StepEvents& events) {
    events = {};
    elapsedTime_ += dt;

    if (shakeTimer_ > 0.0f) {
        shakeTimer_ = std::max(0.0f, shakeTimer_ - dt);
    }

    for (auto& p : particles_) {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vx *= 0.94f;
        p.vy *= 0.94f;
        p.life -= dt;
    }
    particles_.erase(
        std::remove_if(particles_.begin(), particles_.end(), [](const Particle& p) { return p.life <= 0.0f; }),
        particles_.end());

    for (auto& ft : popups_) {
        ft.y -= 28.0f * dt;
        ft.life -= dt;
    }
    popups_.erase(
        std::remove_if(popups_.begin(), popups_.end(), [](const FloatingText& ft) { return ft.life <= 0.0f; }),
        popups_.end());

    if (gameOver_ || victory_) return;
    if (dir_ == Direction::STOP && inputCount_ == 0) return;

    std::uniform_int_distribution<int> delayDist(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC);
    if (dir_ != Direction::STOP) {
        if (!bonusActive_) {
            bonusSpawnTimer_ -= dt;
            if (bonusSpawnTimer_ <= 0.0f) {
                if (SpawnPointOnFreeCell(bonusFruit_, &fruit_)) {
                    bonusActive_ = true;
                    bonusTimer_ = BONUS_LIFETIME_SEC;
                } else {
                    bonusSpawnTimer_ = static_cast<float>(delayDist(rng_));
                }
            }
        } else {
            bonusTimer_ -= dt;
            if (bonusTimer_ <= 0.0f) {
                bonusActive_ = false;
                bonusSpawnTimer_ = static_cast<float>(delayDist(rng_));
            }
        }
    }

    moveTimer_ += dt;
    // Trigger immediately when starting from STOP with queued input.
    if (dir_ != Direction::STOP && moveTimer_ < MoveInterval()) return;
    moveTimer_ = 0.0f;

    if (inputCount_ > 0) {
        dir_ = inputQueue_[0];
        for (int i = 1; i < inputCount_; ++i) {
            inputQueue_[i - 1] = inputQueue_[i];
        }
        --inputCount_;
    }

    if (dir_ == Direction::STOP) return;

    int nextX = head_.x;
    int nextY = head_.y;
    switch (dir_) {
    case Direction::LEFT:  --nextX; break;
    case Direction::RIGHT: ++nextX; break;
    case Direction::UP:    --nextY; break;
    case Direction::DOWN:  ++nextY; break;
    default: break;
    }

    if (mode_ == GameMode::WRAP) {
        if (nextX < 0) nextX = CELL_COUNT - 1;
        else if (nextX >= CELL_COUNT) nextX = 0;
        if (nextY < 0) nextY = CELL_COUNT - 1;
        else if (nextY >= CELL_COUNT) nextY = 0;
    } else {
        if (nextX < 0 || nextX >= CELL_COUNT || nextY < 0 || nextY >= CELL_COUNT) {
            gameOver_ = true;
            shakeTimer_ = 0.28f;
            events.crashed = true;
            SpawnBurst(head_.x, head_.y, 235, 70, 70, 18);
            return;
        }
    }

    bool ateFruit = (nextX == fruit_.x && nextY == fruit_.y);
    bool ateBonus = (bonusActive_ && nextX == bonusFruit_.x && nextY == bonusFruit_.y);
    bool growing = ateFruit || ateBonus;

    // Shift tail first so non-growing movement cleanly vacates the tail tip before collision check.
    head_.dir = dir_;
    SnakeSegment prevTailEnd = tail_.empty() ? head_ : tail_.back();
    SnakeSegment carry = head_;
    for (size_t i = 0; i < tail_.size(); ++i) {
        SnakeSegment tmp = tail_[i];
        tail_[i] = carry;
        carry = tmp;
    }
    if (growing) {
        tail_.push_back(prevTailEnd);
    }

    head_.x = nextX;
    head_.y = nextY;

    for (const auto& seg : tail_) {
        if (seg.x == head_.x && seg.y == head_.y) {
            gameOver_ = true;
            shakeTimer_ = 0.28f;
            events.crashed = true;
            SpawnBurst(head_.x, head_.y, 235, 70, 70, 18);
            return;
        }
    }

    if (ateFruit) {
        score_ += REGULAR_FRUIT_POINTS;
        events.ateFruit = true;
        SpawnBurst(fruit_.x, fruit_.y, 230, 55, 65, 14);
        SpawnPopup(fruit_.x, fruit_.y, REGULAR_FRUIT_POINTS, false);
        if (!SpawnPointOnFreeCell(fruit_, bonusActive_ ? &bonusFruit_ : nullptr)) {
            victory_ = true;
            events.won = true;
            return;
        }
    }

    if (ateBonus) {
        score_ += BONUS_FRUIT_POINTS;
        events.ateBonus = true;
        bonusActive_ = false;
        bonusSpawnTimer_ = static_cast<float>(delayDist(rng_));
        SpawnBurst(bonusFruit_.x, bonusFruit_.y, 255, 210, 60, 22);
        SpawnPopup(bonusFruit_.x, bonusFruit_.y, BONUS_FRUIT_POINTS, true);
    }
}

} // namespace snake
