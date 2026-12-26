namespace SnakeGame_C_Sharp;

internal static class GameConstants
{
    public const int CellSize = 30;
    public const int CellCount = 20;
    public const int BoardSize = CellSize * CellCount; // 600
    public const int HudHeight = 40;
    public const int GameWidth = BoardSize;
    public const int GameHeight = BoardSize + HudHeight; // 640

    public const float BaseMoveInterval = 0.12f;
    public const float MinMoveInterval = 0.06f;
    public const float SpeedStepPerPoint = 0.0008f;

    public const int RegularFruitPoints = 10;
    public const int BonusFruitPoints = 30;
    public const float BonusLifetimeSec = 5.0f;
    public const int BonusMinDelaySec = 10;
    public const int BonusMaxDelaySec = 15;
}

internal enum Direction
{
    Stop = 0,
    Left,
    Right,
    Up,
    Down
}

internal enum GameState
{
    Menu,
    Playing,
    Paused,
    GameOverScreen,
    VictoryScreen
}

internal enum GameMode
{
    Wrap = 0,
    Walls
}

internal struct SnakeSegment(int x, int y, Direction dir)
{
    public int X = x;
    public int Y = y;
    public Direction Dir = dir;
}

internal struct FoodPoint(int x, int y)
{
    public int X = x;
    public int Y = y;
}

internal struct Particle
{
    public float X;
    public float Y;
    public float Vx;
    public float Vy;
    public float Life;
    public float MaxLife;
    public float Radius;
    public byte R;
    public byte G;
    public byte B;
}

internal struct FloatingText
{
    public float X;
    public float Y;
    public float Life;
    public float MaxLife;
    public int Points;
    public bool IsBonus;
}

internal struct StepEvents
{
    public bool AteFruit;
    public bool AteBonus;
    public bool Crashed;
    public bool Won;
}
