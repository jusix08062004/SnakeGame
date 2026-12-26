using static Raylib_cs.Raylib;

namespace SnakeGame_C_Sharp;

internal static class Program
{
    public static void Main()
    {
        using SnakeGame game = new();
        while (!game.ShouldClose())
        {
            game.HandleEvents();
            game.Update(GetFrameTime());
            game.Draw();
        }
    }
}
