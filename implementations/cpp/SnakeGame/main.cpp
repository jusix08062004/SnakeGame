#pragma comment(linker, "/SUBSYSTEM:windows /ENTRY:mainCRTStartup")
#ifdef _DEBUG
#pragma comment(linker, "/NODEFAULTLIB:MSVCRT")
#endif
#include "SnakeGame.h"

int main() {
    snake::SnakeGame game;
    while (!game.ShouldClose()) {
        game.HandleEvents();
        game.Update(GetFrameTime());
        game.Draw();
    }
    return 0;
}
