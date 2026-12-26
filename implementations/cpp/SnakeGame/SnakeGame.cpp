#include "SnakeGame.h"
#include "EmbeddedRes.h"
#include "Resource.h"
#include "Storage.h"

#ifndef WM_SETICON
#define WM_SETICON 0x0080
#define ICON_BIG 1
#define ICON_SMALL 0
#endif

extern "C" {
    __declspec(dllimport) HICON __stdcall LoadIconW(_In_opt_ HINSTANCE, _In_ LPCWSTR);
    __declspec(dllimport) LRESULT __stdcall SendMessageW(_In_ HWND, _In_ UINT, _In_ WPARAM, _In_ LPARAM);
}

namespace snake {

SnakeGame::SnakeGame() {
    SetConfigFlags(FLAG_VSYNC_HINT | FLAG_WINDOW_RESIZABLE);
    InitWindow(GAME_WIDTH, GAME_HEIGHT, "C++ Snake Game");
    SetTargetFPS(60);
    SetExitKey(KEY_NULL);

    HICON hIcon = LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON));
    HWND hwnd = static_cast<HWND>(GetWindowHandle());
    if (hwnd && hIcon) {
        SendMessageW(hwnd, WM_SETICON, ICON_BIG, reinterpret_cast<LPARAM>(hIcon));
        SendMessageW(hwnd, WM_SETICON, ICON_SMALL, reinterpret_cast<LPARAM>(hIcon));
    }

    audio_ = std::make_unique<AudioManager>();
    renderer_ = std::make_unique<Renderer>();

    highScore_ = HighScoreStorage::Load(selectedMode_);
    world_.Reset(selectedMode_);
}

SnakeGame::~SnakeGame() {
    renderer_.reset();
    audio_.reset();
    CloseWindow();
}

void SnakeGame::StartNewRun() {
    highScore_ = HighScoreStorage::Load(selectedMode_);
    world_.Reset(selectedMode_);
    audio_->StartMusic();
    state_ = GameState::PLAYING;
}

void SnakeGame::HandleEvents() {
    if (IsKeyPressed(KEY_F11)) {
        ToggleBorderlessWindowed();
    }
    if (IsKeyPressed(KEY_V)) {
        audio_->ToggleMute();
    }

    if (state_ == GameState::MENU) {
        if (IsKeyPressed(KEY_TAB)) {
            selectedMode_ = (selectedMode_ == GameMode::WRAP) ? GameMode::WALLS : GameMode::WRAP;
            highScore_ = HighScoreStorage::Load(selectedMode_);
        }
        if (IsKeyPressed(KEY_ENTER) || IsKeyPressed(KEY_SPACE)) {
            StartNewRun();
        }
        if (IsKeyPressed(KEY_ESCAPE)) {
            exitRequested_ = true;
        }
    } else if (state_ == GameState::PLAYING) {
        if (IsKeyPressed(KEY_ESCAPE) || IsKeyPressed(KEY_P)) {
            state_ = GameState::PAUSED;
            audio_->PauseMusic();
            return;
        }
        if (IsKeyPressed(KEY_A) || IsKeyPressed(KEY_LEFT))  world_.QueueDirection(Direction::LEFT);
        if (IsKeyPressed(KEY_D) || IsKeyPressed(KEY_RIGHT)) world_.QueueDirection(Direction::RIGHT);
        if (IsKeyPressed(KEY_W) || IsKeyPressed(KEY_UP))    world_.QueueDirection(Direction::UP);
        if (IsKeyPressed(KEY_S) || IsKeyPressed(KEY_DOWN))  world_.QueueDirection(Direction::DOWN);
    } else if (state_ == GameState::PAUSED) {
        if (IsKeyPressed(KEY_ESCAPE) || IsKeyPressed(KEY_P) || IsKeyPressed(KEY_ENTER) || IsKeyPressed(KEY_SPACE)) {
            state_ = GameState::PLAYING;
            audio_->ResumeMusic();
        } else if (IsKeyPressed(KEY_M)) {
            audio_->StopMusic();
            state_ = GameState::MENU;
        }
    } else if (state_ == GameState::GAMEOVER_SCREEN || state_ == GameState::VICTORY_SCREEN) {
        if (IsKeyPressed(KEY_ENTER)) {
            StartNewRun();
        } else if (IsKeyPressed(KEY_M) || IsKeyPressed(KEY_ESCAPE)) {
            audio_->StopMusic();
            state_ = GameState::MENU;
        }
    }
}

void SnakeGame::Update(float deltaTime) {
    audio_->Update();

    StepEvents events{};
    if (state_ == GameState::MENU) {
        // Keep elapsed time ticking for menu pulse animation.
        world_.Update(deltaTime, events);
        return;
    }

    if (state_ != GameState::PLAYING) {
        if (state_ == GameState::GAMEOVER_SCREEN || state_ == GameState::VICTORY_SCREEN) {
            // Allow particles, popups, and screen shake to finish animating after crash.
            world_.Update(deltaTime, events);
        }
        return;
    }

    world_.Update(deltaTime, events);

    if (events.ateFruit || events.ateBonus) {
        audio_->PlayEat();
        if (world_.Score() > highScore_) {
            highScore_ = world_.Score();
            HighScoreStorage::Save(selectedMode_, highScore_);
        }
    }

    if (events.crashed) {
        audio_->StopMusic();
        audio_->PlayGameOver();
        if (world_.Score() > highScore_) {
            highScore_ = world_.Score();
            HighScoreStorage::Save(selectedMode_, highScore_);
        }
        state_ = GameState::GAMEOVER_SCREEN;
    } else if (events.won) {
        audio_->StopMusic();
        if (world_.Score() > highScore_) {
            highScore_ = world_.Score();
            HighScoreStorage::Save(selectedMode_, highScore_);
        }
        state_ = GameState::VICTORY_SCREEN;
    }
}

void SnakeGame::Draw() {
    renderer_->Draw(world_, state_, selectedMode_, highScore_, audio_->IsMuted());
}

bool SnakeGame::ShouldClose() const {
    return exitRequested_ || WindowShouldClose();
}

} // namespace snake
