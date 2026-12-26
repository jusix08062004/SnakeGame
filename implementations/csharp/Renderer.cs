using Raylib_cs;
using System.Numerics;
using static Raylib_cs.Raylib;

namespace SnakeGame_C_Sharp;

/// <summary>
/// Renders the virtual 600x640 game canvas and scales it with letterboxing.
/// </summary>
internal sealed class Renderer : IDisposable
{
    private readonly RenderTexture2D _canvas;
    private readonly RenderTexture2D _menuBgTex;
    private readonly RenderTexture2D _boardBgTex;
    private readonly Texture2D _spriteSheet;

    private readonly Rectangle _headSource;
    private readonly Rectangle _headDeadSource;
    private readonly Rectangle _bodyStraightSource;
    private readonly Rectangle _bodyTailSource;
    private readonly Rectangle _fruitSource;
    private readonly Rectangle _bodyCornerTL;
    private readonly Rectangle _bodyCornerTR;
    private readonly Rectangle _bodyCornerBL;
    private readonly Rectangle _bodyCornerBR;
    private bool _disposed;

    public Renderer()
    {
        byte[] bodyBytes = ResourceLoader.GetResourceBytes("snake_body.png");
        Image bodyImg = LoadImageFromMemory(".png", bodyBytes);
        _spriteSheet = LoadTextureFromImage(bodyImg);
        SetTextureFilter(_spriteSheet, TextureFilter.Bilinear);
        UnloadImage(bodyImg);

        _canvas = LoadRenderTexture(GameConstants.GameWidth, GameConstants.GameHeight);
        SetTextureFilter(_canvas.Texture, TextureFilter.Bilinear);

        // Pre-bake static menu gradient and 20x20 checkerboard once.
        _menuBgTex = LoadRenderTexture(GameConstants.GameWidth, GameConstants.GameHeight);
        BeginTextureMode(_menuBgTex);
        for (int y = 0; y < GameConstants.GameHeight; y += 4)
        {
            byte g = (byte)(18 + y * 34 / GameConstants.GameHeight);
            DrawRectangle(0, y, GameConstants.GameWidth, 4, new Color((byte)10, g, (byte)18, (byte)255));
        }
        EndTextureMode();

        _boardBgTex = LoadRenderTexture(GameConstants.BoardSize, GameConstants.BoardSize);
        BeginTextureMode(_boardBgTex);
        ClearBackground(new Color(38, 114, 56, 255));
        Color light = new(46, 132, 66, 255);
        for (int row = 0; row < GameConstants.CellCount; ++row)
        {
            for (int col = 0; col < GameConstants.CellCount; ++col)
            {
                if ((row + col) % 2 != 0)
                {
                    DrawRectangle(col * GameConstants.CellSize, row * GameConstants.CellSize, GameConstants.CellSize, GameConstants.CellSize, light);
                }
            }
        }
        EndTextureMode();

        float stride = _spriteSheet.Width / 3.0f;
        float pad = stride * (8.0f / 144.0f);
        float tile = stride - 2.0f * pad;
        _headSource = new Rectangle(0.0f * stride + pad, 0.0f * stride + pad, tile, tile);
        _bodyCornerTL = new Rectangle(1.0f * stride + pad, 0.0f * stride + pad, tile, tile);
        _bodyCornerTR = new Rectangle(2.0f * stride + pad, 0.0f * stride + pad, tile, tile);
        _headDeadSource = new Rectangle(0.0f * stride + pad, 1.0f * stride + pad, tile, tile);
        _bodyCornerBL = new Rectangle(1.0f * stride + pad, 1.0f * stride + pad, tile, tile);
        _bodyCornerBR = new Rectangle(2.0f * stride + pad, 1.0f * stride + pad, tile, tile);
        _fruitSource = new Rectangle(0.0f * stride + pad, 2.0f * stride + pad, tile, tile);
        _bodyTailSource = new Rectangle(1.0f * stride + pad, 2.0f * stride + pad, tile, tile);
        _bodyStraightSource = new Rectangle(2.0f * stride + pad, 2.0f * stride + pad, tile, tile);
    }

    public void Draw(SnakeWorld world, GameState state, GameMode menuMode, int highScore, bool muted)
    {
        BeginTextureMode(_canvas);
        ClearBackground(Color.DarkGray);

        if (state == GameState.Menu)
        {
            DrawMenu(menuMode, highScore, muted, world.ElapsedTime);
        }
        else
        {
            DrawBoardAndWorld(world, state, highScore, muted);
            if (state is GameState.Paused or GameState.GameOverScreen or GameState.VictoryScreen)
            {
                DrawOverlay(state, world.Score, highScore);
            }
        }

        EndTextureMode();

        BeginDrawing();
        ClearBackground(Color.Black);

        float scaleX = (float)GetScreenWidth() / GameConstants.GameWidth;
        float scaleY = (float)GetScreenHeight() / GameConstants.GameHeight;
        float scale = Math.Min(scaleX, scaleY);
        float destW = GameConstants.GameWidth * scale;
        float destH = GameConstants.GameHeight * scale;
        float offsetX = (GetScreenWidth() - destW) * 0.5f;
        float offsetY = (GetScreenHeight() - destH) * 0.5f;

        Rectangle src = new(0.0f, 0.0f, _canvas.Texture.Width, -_canvas.Texture.Height);
        Rectangle dest = new(offsetX, offsetY, destW, destH);
        DrawTexturePro(_canvas.Texture, src, dest, Vector2.Zero, 0.0f, Color.White);

        EndDrawing();
    }

    private void DrawMenu(GameMode menuMode, int highScore, bool muted, float time)
    {
        DrawTextureRec(_menuBgTex.Texture, new Rectangle(0.0f, 0.0f, GameConstants.GameWidth, -GameConstants.GameHeight), Vector2.Zero, Color.White);

        float bob = MathF.Sin(time * 2.5f) * 4.0f;
        Rectangle decoDst = new(GameConstants.BoardSize * 0.5f - 36.0f, 95.0f + bob, 72.0f, 72.0f);
        DrawTexturePro(_spriteSheet, _headSource, decoDst, Vector2.Zero, 0.0f, Color.White);

        const string title = "C# SNAKE GAME";
        DrawText(title, (GameConstants.BoardSize - MeasureText(title, 38)) / 2, 190, 38, Color.Green);

        const string startPrompt = "Press [ENTER] to Start";
        byte pulse = (byte)(190 + 65 * MathF.Sin(time * 4.0f));
        DrawText(startPrompt, (GameConstants.BoardSize - MeasureText(startPrompt, 22)) / 2, 265, 22,
            new Color((byte)245, (byte)245, (byte)245, pulse));

        string modeText = menuMode == GameMode.Wrap
            ? "[TAB] Mode: WRAP (No Walls)"
            : "[TAB] Mode: WALLS (Classic)";
        Color modeColor = menuMode == GameMode.Wrap ? Color.SkyBlue : Color.Orange;
        DrawText(modeText, (GameConstants.BoardSize - MeasureText(modeText, 20)) / 2, 320, 20, modeColor);

        string hsText = $"HIGH SCORE: {highScore:D4}";
        DrawText(hsText, (GameConstants.BoardSize - MeasureText(hsText, 22)) / 2, 375, 22, Color.Gold);

        const string authorText = "v1.2.0  |  by JusiX (@jusix08062004)";
        DrawText(authorText, (GameConstants.BoardSize - MeasureText(authorText, 17)) / 2, 430, 17,
            new Color((byte)135, (byte)195, (byte)150, (byte)255));

        const string controls = "WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute";
        DrawText(controls, (GameConstants.BoardSize - MeasureText(controls, 16)) / 2, 540, 16, Color.LightGray);

        string footer = $"[F11] Fullscreen   |   Audio: {(muted ? "MUTED" : "ON")}   |   [ESC] Exit";
        DrawText(footer, (GameConstants.BoardSize - MeasureText(footer, 15)) / 2, 575, 15, Color.Gray);
    }

    private void DrawBoardAndWorld(SnakeWorld world, GameState state, int highScore, bool muted)
    {
        float shakeX = 0.0f;
        float shakeY = 0.0f;
        if (world.ShakeTimer > 0.0f)
        {
            float mag = (world.ShakeTimer / 0.28f) * 6.0f;
            shakeX = MathF.Sin(world.ElapsedTime * 75.0f) * mag;
            shakeY = MathF.Cos(world.ElapsedTime * 63.0f) * mag;
        }

        DrawTextureRec(_boardBgTex.Texture, new Rectangle(0.0f, 0.0f, GameConstants.BoardSize, -GameConstants.BoardSize), new Vector2(shakeX, shakeY), Color.White);

        if (world.Mode == GameMode.Walls)
        {
            DrawRectangleLinesEx(
                new Rectangle(shakeX, shakeY, GameConstants.BoardSize, GameConstants.BoardSize),
                4.0f,
                new Color((byte)220, (byte)75, (byte)55, (byte)220));
        }

        FoodPoint fruit = world.Fruit;
        float fruitPulse = 1.0f + 0.06f * MathF.Sin(world.ElapsedTime * 5.0f);
        float fruitSize = GameConstants.CellSize * fruitPulse;
        Rectangle destFruit = new(
            fruit.X * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeX,
            fruit.Y * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeY,
            fruitSize,
            fruitSize);
        DrawTexturePro(_spriteSheet, _fruitSource, destFruit, new Vector2(fruitSize * 0.5f, fruitSize * 0.5f), 0.0f, Color.White);

        if (world.IsBonusActive)
        {
            FoodPoint bonus = world.BonusFruit;
            float bPulse = 1.05f + 0.10f * MathF.Sin(world.ElapsedTime * 9.0f);
            float bSize = GameConstants.CellSize * bPulse;
            float alpha = world.BonusTimer < 2.0f ? 0.45f + 0.55f * MathF.Sin(world.BonusTimer * 14.0f) : 1.0f;
            float cx = bonus.X * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeX;
            float cy = bonus.Y * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeY;

            DrawCircle((int)cx, (int)cy, GameConstants.CellSize * 0.55f, Fade(Color.Gold, 0.28f * alpha));
            DrawTexturePro(_spriteSheet, _fruitSource, new Rectangle(cx, cy, bSize, bSize),
                new Vector2(bSize * 0.5f, bSize * 0.5f), 0.0f, Fade(Color.Gold, alpha));

            float ratio = Math.Clamp(world.BonusTimer / GameConstants.BonusLifetimeSec, 0.0f, 1.0f);
            DrawRectangle(
                bonus.X * GameConstants.CellSize + 3 + (int)shakeX,
                bonus.Y * GameConstants.CellSize + GameConstants.CellSize - 4 + (int)shakeY,
                (int)((GameConstants.CellSize - 6) * ratio),
                3,
                Color.Gold);
        }

        IReadOnlyList<SnakeSegment> tail = world.Tail;
        for (int i = 0; i < tail.Count; ++i)
        {
            Rectangle destRec = new(
                tail[i].X * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeX,
                tail[i].Y * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeY,
                GameConstants.CellSize,
                GameConstants.CellSize);
            Vector2 origin = new(GameConstants.CellSize * 0.5f, GameConstants.CellSize * 0.5f);

            Direction currentDir = tail[i].Dir;
            Direction nextDir = i == tail.Count - 1 ? tail[i].Dir : tail[i + 1].Dir;
            Rectangle currentSource = _bodyStraightSource;
            float rotation = 0.0f;

            if (i == tail.Count - 1)
            {
                currentSource = _bodyTailSource;
                rotation = currentDir switch
                {
                    Direction.Up => 0.0f,
                    Direction.Down => 180.0f,
                    Direction.Left => 270.0f,
                    Direction.Right => 90.0f,
                    _ => 0.0f
                };
            }
            else if (currentDir == nextDir)
            {
                if (currentDir is Direction.Left or Direction.Right) rotation = 90.0f;
            }
            else
            {
                if ((nextDir == Direction.Up && currentDir == Direction.Right) || (nextDir == Direction.Left && currentDir == Direction.Down))
                    currentSource = _bodyCornerTL;
                else if ((nextDir == Direction.Up && currentDir == Direction.Left) || (nextDir == Direction.Right && currentDir == Direction.Down))
                    currentSource = _bodyCornerTR;
                else if ((nextDir == Direction.Down && currentDir == Direction.Right) || (nextDir == Direction.Left && currentDir == Direction.Up))
                    currentSource = _bodyCornerBL;
                else if ((nextDir == Direction.Down && currentDir == Direction.Left) || (nextDir == Direction.Right && currentDir == Direction.Up))
                    currentSource = _bodyCornerBR;
            }

            DrawTexturePro(_spriteSheet, currentSource, destRec, origin, rotation, Color.White);
        }

        SnakeSegment head = world.Head;
        float headAngle = head.Dir switch
        {
            Direction.Up => 0.0f,
            Direction.Right => 90.0f,
            Direction.Down => 180.0f,
            Direction.Left => 270.0f,
            _ => 0.0f
        };
        Rectangle destHeadRec = new(
            head.X * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeX,
            head.Y * GameConstants.CellSize + GameConstants.CellSize * 0.5f + shakeY,
            GameConstants.CellSize,
            GameConstants.CellSize);
        Vector2 headOrigin = new(GameConstants.CellSize * 0.5f, GameConstants.CellSize * 0.5f);
        Rectangle currentHeadSource = state == GameState.GameOverScreen ? _headDeadSource : _headSource;
        DrawTexturePro(_spriteSheet, currentHeadSource, destHeadRec, headOrigin, headAngle + 180.0f, Color.White);

        foreach (Particle p in world.Particles)
        {
            float a = Math.Clamp(p.Life / p.MaxLife, 0.0f, 1.0f);
            DrawCircle((int)(p.X + shakeX), (int)(p.Y + shakeY), p.Radius * a,
                new Color(p.R, p.G, p.B, (byte)(255 * a)));
        }

        foreach (FloatingText ft in world.Popups)
        {
            float a = Math.Clamp(ft.Life / ft.MaxLife, 0.0f, 1.0f);
            Color c = ft.IsBonus ? Color.Gold : Color.RayWhite;
            c.A = (byte)(255 * a);
            string txt = $"+{ft.Points}";
            int tw = MeasureText(txt, 18);
            DrawText(txt, (int)(ft.X - tw * 0.5f + shakeX), (int)(ft.Y + shakeY), 18, c);
        }

        DrawRectangle(0, GameConstants.BoardSize, GameConstants.GameWidth, GameConstants.HudHeight, new Color((byte)14, (byte)18, (byte)22, (byte)255));
        DrawLine(0, GameConstants.BoardSize, GameConstants.GameWidth, GameConstants.BoardSize, new Color((byte)45, (byte)70, (byte)55, (byte)255));
        DrawText($"SCORE: {world.Score:D4}", 14, GameConstants.BoardSize + 10, 20, Color.RayWhite);
        DrawText($"SPD: {(int)world.SpeedPercent}%", 170, GameConstants.BoardSize + 10, 20, Color.Green);
        DrawText($"BEST: {highScore:D4}", 290, GameConstants.BoardSize + 10, 20, Color.Gold);

        string modeBadge = world.Mode == GameMode.Wrap ? "WRAP" : "WALL";
        DrawText(modeBadge, 445, GameConstants.BoardSize + 11, 18, world.Mode == GameMode.Wrap ? Color.SkyBlue : Color.Orange);
        DrawText(muted ? "[MUTE]" : "[SND]", 512, GameConstants.BoardSize + 11, 18, muted ? Color.Red : Color.LightGray);
    }

    private static void DrawOverlay(GameState state, int score, int highScore)
    {
        DrawRectangle(0, 0, GameConstants.BoardSize, GameConstants.BoardSize, Fade(Color.Black, 0.65f));

        if (state == GameState.Paused)
        {
            const string title = "PAUSED";
            DrawText(title, (GameConstants.BoardSize - MeasureText(title, 38)) / 2, GameConstants.BoardSize / 2 - 50, 38, Color.RayWhite);
            const string sub1 = "[ENTER / P / SPACE] Resume";
            DrawText(sub1, (GameConstants.BoardSize - MeasureText(sub1, 20)) / 2, GameConstants.BoardSize / 2 + 10, 20, Color.LightGray);
            const string sub2 = "[M] Main Menu";
            DrawText(sub2, (GameConstants.BoardSize - MeasureText(sub2, 20)) / 2, GameConstants.BoardSize / 2 + 42, 20, Color.Gray);
            return;
        }

        bool isWin = state == GameState.VictoryScreen;
        string endTitle = isWin ? "YOU WIN!" : "GAME OVER";
        Color titleColor = isWin ? Color.Gold : Color.Red;
        DrawText(endTitle, (GameConstants.BoardSize - MeasureText(endTitle, 40)) / 2, GameConstants.BoardSize / 2 - 65, 40, titleColor);

        string scText = $"SCORE: {score}   |   BEST: {highScore}";
        DrawText(scText, (GameConstants.BoardSize - MeasureText(scText, 22)) / 2, GameConstants.BoardSize / 2 - 10, 22, Color.RayWhite);

        const string p1 = "[ENTER] Play Again";
        DrawText(p1, (GameConstants.BoardSize - MeasureText(p1, 20)) / 2, GameConstants.BoardSize / 2 + 35, 20, Color.Green);
        const string p2 = "[M / ESC] Main Menu";
        DrawText(p2, (GameConstants.BoardSize - MeasureText(p2, 20)) / 2, GameConstants.BoardSize / 2 + 68, 20, Color.LightGray);
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        UnloadRenderTexture(_menuBgTex);
        UnloadRenderTexture(_boardBgTex);
        UnloadRenderTexture(_canvas);
        UnloadTexture(_spriteSheet);
    }
}
