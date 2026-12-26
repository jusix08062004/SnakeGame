#pragma once
#include "Config.h"
#include "SnakeWorld.h"
#include <raylib.h>

namespace snake {

/// Renders the virtual 600x640 game canvas and scales it with letterboxing.
class Renderer {
public:
    Renderer();
    ~Renderer();

    Renderer(const Renderer&) = delete;
    Renderer& operator=(const Renderer&) = delete;

    void Draw(const SnakeWorld& world, GameState state, GameMode menuMode, int highScore, bool muted);

private:
    void DrawMenu(GameMode menuMode, int highScore, bool muted, float time);
    void DrawBoardAndWorld(const SnakeWorld& world, GameState state, int highScore, bool muted);
    void DrawOverlay(GameState state, int score, int highScore);

    RenderTexture2D canvas_{};
    RenderTexture2D menuBgTex_{};
    RenderTexture2D boardBgTex_{};
    Texture2D spriteSheet_{};

    Rectangle headSource_{};
    Rectangle headDeadSource_{};
    Rectangle bodyStraightSource_{};
    Rectangle bodyTailSource_{};
    Rectangle fruitSource_{};
    Rectangle bodyCornerTL_{};
    Rectangle bodyCornerTR_{};
    Rectangle bodyCornerBL_{};
    Rectangle bodyCornerBR_{};
};

} // namespace snake
