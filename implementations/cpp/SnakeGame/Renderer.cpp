#include "Renderer.h"
#include "EmbeddedRes.h"
#include "Resource.h"
#include <algorithm>
#include <cmath>

namespace snake {

Renderer::Renderer() {
    DWORD sz = 0;
    const unsigned char* buf = GetEmbeddedResource(IDR_SNAKE_BODY, &sz);
    if (buf && sz > 0) {
        Image bodyImg = LoadImageFromMemory(".png", buf, static_cast<int>(sz));
        spriteSheet_ = LoadTextureFromImage(bodyImg);
        SetTextureFilter(spriteSheet_, TEXTURE_FILTER_BILINEAR);
        UnloadImage(bodyImg);
    }

    canvas_ = LoadRenderTexture(GAME_WIDTH, GAME_HEIGHT);
    SetTextureFilter(canvas_.texture, TEXTURE_FILTER_BILINEAR);

    // Pre-bake static menu gradient and 20x20 checkerboard once to avoid hundreds of draw calls per frame.
    menuBgTex_ = LoadRenderTexture(GAME_WIDTH, GAME_HEIGHT);
    BeginTextureMode(menuBgTex_);
    for (int y = 0; y < GAME_HEIGHT; y += 4) {
        unsigned char g = static_cast<unsigned char>(18 + y * 34 / GAME_HEIGHT);
        DrawRectangle(0, y, GAME_WIDTH, 4, { 10, g, 18, 255 });
    }
    EndTextureMode();

    boardBgTex_ = LoadRenderTexture(BOARD_SIZE, BOARD_SIZE);
    BeginTextureMode(boardBgTex_);
    ClearBackground({ 38, 114, 56, 255 });
    const Color light = { 46, 132, 66, 255 };
    for (int row = 0; row < CELL_COUNT; ++row) {
        for (int col = 0; col < CELL_COUNT; ++col) {
            if ((row + col) % 2 != 0) {
                DrawRectangle(col * CELL_SIZE, row * CELL_SIZE, CELL_SIZE, CELL_SIZE, light);
            }
        }
    }
    EndTextureMode();

    const float stride = static_cast<float>(spriteSheet_.width) / 3.0f;
    const float pad = stride * (8.0f / 144.0f);
    const float tile = stride - 2.0f * pad;
    headSource_         = { 0.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    bodyCornerTL_       = { 1.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    bodyCornerTR_       = { 2.0f * stride + pad, 0.0f * stride + pad, tile, tile };
    headDeadSource_     = { 0.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    bodyCornerBL_       = { 1.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    bodyCornerBR_       = { 2.0f * stride + pad, 1.0f * stride + pad, tile, tile };
    fruitSource_        = { 0.0f * stride + pad, 2.0f * stride + pad, tile, tile };
    bodyTailSource_     = { 1.0f * stride + pad, 2.0f * stride + pad, tile, tile };
    bodyStraightSource_ = { 2.0f * stride + pad, 2.0f * stride + pad, tile, tile };
}

Renderer::~Renderer() {
    UnloadRenderTexture(menuBgTex_);
    UnloadRenderTexture(boardBgTex_);
    UnloadRenderTexture(canvas_);
    UnloadTexture(spriteSheet_);
}

void Renderer::Draw(const SnakeWorld& world, GameState state, GameMode menuMode, int highScore, bool muted) {
    BeginTextureMode(canvas_);
    ClearBackground(DARKGRAY);

    if (state == GameState::MENU) {
        DrawMenu(menuMode, highScore, muted, world.ElapsedTime());
    } else {
        DrawBoardAndWorld(world, state, highScore, muted);
        if (state == GameState::PAUSED || state == GameState::GAMEOVER_SCREEN || state == GameState::VICTORY_SCREEN) {
            DrawOverlay(state, world.Score(), highScore);
        }
    }

    EndTextureMode();

    BeginDrawing();
    ClearBackground(BLACK);

    const float scaleX = static_cast<float>(GetScreenWidth()) / static_cast<float>(GAME_WIDTH);
    const float scaleY = static_cast<float>(GetScreenHeight()) / static_cast<float>(GAME_HEIGHT);
    const float scale = std::min(scaleX, scaleY);
    const float destW = GAME_WIDTH * scale;
    const float destH = GAME_HEIGHT * scale;
    const float offsetX = (GetScreenWidth() - destW) * 0.5f;
    const float offsetY = (GetScreenHeight() - destH) * 0.5f;

    Rectangle src = { 0.0f, 0.0f, static_cast<float>(canvas_.texture.width), -static_cast<float>(canvas_.texture.height) };
    Rectangle dest = { offsetX, offsetY, destW, destH };
    DrawTexturePro(canvas_.texture, src, dest, { 0.0f, 0.0f }, 0.0f, WHITE);

    EndDrawing();
}

void Renderer::DrawMenu(GameMode menuMode, int highScore, bool muted, float time) {
    DrawTextureRec(menuBgTex_.texture, { 0.0f, 0.0f, static_cast<float>(GAME_WIDTH), -static_cast<float>(GAME_HEIGHT) }, { 0.0f, 0.0f }, WHITE);

    // Subtle decorative emblem
    float bob = std::sin(time * 2.5f) * 4.0f;
    Rectangle decoDst = { BOARD_SIZE * 0.5f - 36.0f, 95.0f + bob, 72.0f, 72.0f };
    DrawTexturePro(spriteSheet_, headSource_, decoDst, { 0.0f, 0.0f }, 0.0f, WHITE);

    const char* title = "C++ SNAKE GAME";
    int titleW = MeasureText(title, 38);
    DrawText(title, (BOARD_SIZE - titleW) / 2, 190, 38, GREEN);

    const char* startPrompt = "Press [ENTER] to Start";
    int startW = MeasureText(startPrompt, 22);
    unsigned char pulse = static_cast<unsigned char>(190 + 65 * std::sin(time * 4.0f));
    DrawText(startPrompt, (BOARD_SIZE - startW) / 2, 265, 22, { 245, 245, 245, pulse });

    const char* modeText = (menuMode == GameMode::WRAP)
        ? "[TAB] Mode: WRAP (No Walls)"
        : "[TAB] Mode: WALLS (Classic)";
    Color modeColor = (menuMode == GameMode::WRAP) ? SKYBLUE : ORANGE;
    int modeW = MeasureText(modeText, 20);
    DrawText(modeText, (BOARD_SIZE - modeW) / 2, 320, 20, modeColor);

    const char* hsText = TextFormat("HIGH SCORE: %04d", highScore);
    int hsW = MeasureText(hsText, 22);
    DrawText(hsText, (BOARD_SIZE - hsW) / 2, 375, 22, GOLD);

    const char* authorText = "v1.2.0  |  by JusiX (@jusix08062004)";
    int authW = MeasureText(authorText, 17);
    DrawText(authorText, (BOARD_SIZE - authW) / 2, 430, 17, { 135, 195, 150, 255 });

    const char* controls = "WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute";
    int ctrlW = MeasureText(controls, 16);
    DrawText(controls, (BOARD_SIZE - ctrlW) / 2, 540, 16, LIGHTGRAY);

    const char* footer = TextFormat("[F11] Fullscreen   |   Audio: %s   |   [ESC] Exit", muted ? "MUTED" : "ON");
    int footW = MeasureText(footer, 15);
    DrawText(footer, (BOARD_SIZE - footW) / 2, 575, 15, GRAY);
}

void Renderer::DrawBoardAndWorld(const SnakeWorld& world, GameState state, int highScore, bool muted) {
    float shakeX = 0.0f;
    float shakeY = 0.0f;
    if (world.ShakeTimer() > 0.0f) {
        float mag = (world.ShakeTimer() / 0.28f) * 6.0f;
        shakeX = std::sin(world.ElapsedTime() * 75.0f) * mag;
        shakeY = std::cos(world.ElapsedTime() * 63.0f) * mag;
    }

    DrawTextureRec(boardBgTex_.texture, { 0.0f, 0.0f, static_cast<float>(BOARD_SIZE), -static_cast<float>(BOARD_SIZE) }, { shakeX, shakeY }, WHITE);

    if (world.Mode() == GameMode::WALLS) {
        DrawRectangleLinesEx({ shakeX, shakeY, static_cast<float>(BOARD_SIZE), static_cast<float>(BOARD_SIZE) }, 4.0f, { 220, 75, 55, 220 });
    }

    // Regular fruit with gentle pulse
    const FoodPoint& fruit = world.Fruit();
    float fruitPulse = 1.0f + 0.06f * std::sin(world.ElapsedTime() * 5.0f);
    float fruitSize = CELL_SIZE * fruitPulse;
    Rectangle destFruit = {
        fruit.x * CELL_SIZE + CELL_SIZE * 0.5f + shakeX,
        fruit.y * CELL_SIZE + CELL_SIZE * 0.5f + shakeY,
        fruitSize,
        fruitSize
    };
    DrawTexturePro(spriteSheet_, fruitSource_, destFruit, { fruitSize * 0.5f, fruitSize * 0.5f }, 0.0f, WHITE);

    // Bonus fruit with golden glow and countdown bar
    if (world.IsBonusActive()) {
        const FoodPoint& bonus = world.BonusFruit();
        float bPulse = 1.05f + 0.10f * std::sin(world.ElapsedTime() * 9.0f);
        float bSize = CELL_SIZE * bPulse;
        float alpha = (world.BonusTimer() < 2.0f) ? (0.45f + 0.55f * std::sin(world.BonusTimer() * 14.0f)) : 1.0f;
        float cx = bonus.x * CELL_SIZE + CELL_SIZE * 0.5f + shakeX;
        float cy = bonus.y * CELL_SIZE + CELL_SIZE * 0.5f + shakeY;

        DrawCircle(static_cast<int>(cx), static_cast<int>(cy), CELL_SIZE * 0.55f, Fade(GOLD, 0.28f * alpha));
        DrawTexturePro(spriteSheet_, fruitSource_, { cx, cy, bSize, bSize }, { bSize * 0.5f, bSize * 0.5f }, 0.0f, Fade(GOLD, alpha));

        float ratio = std::clamp(world.BonusTimer() / BONUS_LIFETIME_SEC, 0.0f, 1.0f);
        DrawRectangle(bonus.x * CELL_SIZE + 3 + static_cast<int>(shakeX), bonus.y * CELL_SIZE + CELL_SIZE - 4 + static_cast<int>(shakeY),
                      static_cast<int>((CELL_SIZE - 6) * ratio), 3, GOLD);
    }

    // Snake tail & body
    const auto& tail = world.Tail();
    for (size_t i = 0; i < tail.size(); ++i) {
        Rectangle destRec = {
            tail[i].x * CELL_SIZE + CELL_SIZE * 0.5f + shakeX,
            tail[i].y * CELL_SIZE + CELL_SIZE * 0.5f + shakeY,
            static_cast<float>(CELL_SIZE),
            static_cast<float>(CELL_SIZE)
        };
        Vector2 origin = { CELL_SIZE * 0.5f, CELL_SIZE * 0.5f };

        Direction currentDir = tail[i].dir;
        Direction nextDir = (i == tail.size() - 1) ? tail[i].dir : tail[i + 1].dir;
        Rectangle currentSource = bodyStraightSource_;
        float rotation = 0.0f;

        if (i == tail.size() - 1) {
            currentSource = bodyTailSource_;
            switch (currentDir) {
            case Direction::UP:    rotation = 0.0f;   break;
            case Direction::DOWN:  rotation = 180.0f; break;
            case Direction::LEFT:  rotation = 270.0f; break;
            case Direction::RIGHT: rotation = 90.0f;  break;
            default:               rotation = 0.0f;   break;
            }
        } else if (currentDir == nextDir) {
            if (currentDir == Direction::LEFT || currentDir == Direction::RIGHT) {
                rotation = 90.0f;
            }
        } else {
            if ((nextDir == Direction::UP && currentDir == Direction::RIGHT) || (nextDir == Direction::LEFT && currentDir == Direction::DOWN))
                currentSource = bodyCornerTL_;
            else if ((nextDir == Direction::UP && currentDir == Direction::LEFT) || (nextDir == Direction::RIGHT && currentDir == Direction::DOWN))
                currentSource = bodyCornerTR_;
            else if ((nextDir == Direction::DOWN && currentDir == Direction::RIGHT) || (nextDir == Direction::LEFT && currentDir == Direction::UP))
                currentSource = bodyCornerBL_;
            else if ((nextDir == Direction::DOWN && currentDir == Direction::LEFT) || (nextDir == Direction::RIGHT && currentDir == Direction::UP))
                currentSource = bodyCornerBR_;
        }

        DrawTexturePro(spriteSheet_, currentSource, destRec, origin, rotation, WHITE);
    }

    // Snake head
    const SnakeSegment& head = world.Head();
    float headAngle = 0.0f;
    switch (head.dir) {
    case Direction::UP:    headAngle = 0.0f;   break;
    case Direction::RIGHT: headAngle = 90.0f;  break;
    case Direction::DOWN:  headAngle = 180.0f; break;
    case Direction::LEFT:  headAngle = 270.0f; break;
    default:               headAngle = 0.0f;   break;
    }
    Rectangle destHeadRec = {
        head.x * CELL_SIZE + CELL_SIZE * 0.5f + shakeX,
        head.y * CELL_SIZE + CELL_SIZE * 0.5f + shakeY,
        static_cast<float>(CELL_SIZE),
        static_cast<float>(CELL_SIZE)
    };
    Vector2 headOrigin = { CELL_SIZE * 0.5f, CELL_SIZE * 0.5f };
    Rectangle currentHeadSource = (state == GameState::GAMEOVER_SCREEN) ? headDeadSource_ : headSource_;
    DrawTexturePro(spriteSheet_, currentHeadSource, destHeadRec, headOrigin, headAngle + 180.0f, WHITE);

    // Particles
    for (const auto& p : world.Particles()) {
        float a = std::clamp(p.life / p.maxLife, 0.0f, 1.0f);
        DrawCircle(static_cast<int>(p.x + shakeX), static_cast<int>(p.y + shakeY), p.radius * a, { p.r, p.g, p.b, static_cast<unsigned char>(255 * a) });
    }

    // Floating score popups
    for (const auto& ft : world.Popups()) {
        float a = std::clamp(ft.life / ft.maxLife, 0.0f, 1.0f);
        Color c = ft.isBonus ? GOLD : RAYWHITE;
        c.a = static_cast<unsigned char>(255 * a);
        const char* txt = TextFormat("+%d", ft.points);
        int tw = MeasureText(txt, 18);
        DrawText(txt, static_cast<int>(ft.x - tw * 0.5f + shakeX), static_cast<int>(ft.y + shakeY), 18, c);
    }

    // HUD bar
    DrawRectangle(0, BOARD_SIZE, GAME_WIDTH, HUD_HEIGHT, { 14, 18, 22, 255 });
    DrawLine(0, BOARD_SIZE, GAME_WIDTH, BOARD_SIZE, { 45, 70, 55, 255 });
    DrawText(TextFormat("SCORE: %04d", world.Score()), 14, BOARD_SIZE + 10, 20, RAYWHITE);
    DrawText(TextFormat("SPD: %d%%", static_cast<int>(world.SpeedPercent())), 170, BOARD_SIZE + 10, 20, GREEN);
    DrawText(TextFormat("BEST: %04d", highScore), 290, BOARD_SIZE + 10, 20, GOLD);

    const char* modeBadge = (world.Mode() == GameMode::WRAP) ? "WRAP" : "WALL";
    DrawText(modeBadge, 445, BOARD_SIZE + 11, 18, (world.Mode() == GameMode::WRAP) ? SKYBLUE : ORANGE);
    DrawText(muted ? "[MUTE]" : "[SND]", 512, BOARD_SIZE + 11, 18, muted ? RED : LIGHTGRAY);
}

void Renderer::DrawOverlay(GameState state, int score, int highScore) {
    DrawRectangle(0, 0, BOARD_SIZE, BOARD_SIZE, Fade(BLACK, 0.65f));

    if (state == GameState::PAUSED) {
        const char* title = "PAUSED";
        DrawText(title, (BOARD_SIZE - MeasureText(title, 38)) / 2, BOARD_SIZE / 2 - 50, 38, RAYWHITE);
        const char* sub1 = "[ENTER / P / SPACE] Resume";
        DrawText(sub1, (BOARD_SIZE - MeasureText(sub1, 20)) / 2, BOARD_SIZE / 2 + 10, 20, LIGHTGRAY);
        const char* sub2 = "[M] Main Menu";
        DrawText(sub2, (BOARD_SIZE - MeasureText(sub2, 20)) / 2, BOARD_SIZE / 2 + 42, 20, GRAY);
        return;
    }

    const bool isWin = (state == GameState::VICTORY_SCREEN);
    const char* title = isWin ? "YOU WIN!" : "GAME OVER";
    Color titleColor = isWin ? GOLD : RED;
    DrawText(title, (BOARD_SIZE - MeasureText(title, 40)) / 2, BOARD_SIZE / 2 - 65, 40, titleColor);

    const char* scText = TextFormat("SCORE: %d   |   BEST: %d", score, highScore);
    DrawText(scText, (BOARD_SIZE - MeasureText(scText, 22)) / 2, BOARD_SIZE / 2 - 10, 22, RAYWHITE);

    const char* p1 = "[ENTER] Play Again";
    DrawText(p1, (BOARD_SIZE - MeasureText(p1, 20)) / 2, BOARD_SIZE / 2 + 35, 20, GREEN);
    const char* p2 = "[M / ESC] Main Menu";
    DrawText(p2, (BOARD_SIZE - MeasureText(p2, 20)) / 2, BOARD_SIZE / 2 + 68, 20, LIGHTGRAY);
}

} // namespace snake
