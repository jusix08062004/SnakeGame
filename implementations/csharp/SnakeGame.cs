using Raylib_cs;
using static Raylib_cs.Raylib;

namespace SnakeGame_C_Sharp;

/// <summary>
/// Application orchestrator: owns window lifecycle, subsystems, and state transitions.
/// </summary>
internal sealed class SnakeGame : IDisposable
{
    private readonly AudioManager _audio;
    private readonly Renderer _renderer;
    private readonly SnakeWorld _world = new();

    private GameState _state = GameState.Menu;
    private GameMode _selectedMode = GameMode.Wrap;
    private int _highScore;
    private bool _exitRequested;
    private bool _disposed;

    public SnakeGame()
    {
        SetConfigFlags(ConfigFlags.VSyncHint | ConfigFlags.ResizableWindow);
        InitWindow(GameConstants.GameWidth, GameConstants.GameHeight, "C# Snake Game");
        SetTargetFPS(60);
        SetExitKey(KeyboardKey.Null);

        byte[] iconBytes = ResourceLoader.GetResourceBytes("snake.png");
        Image appIcon = LoadImageFromMemory(".png", iconBytes);
        SetWindowIcon(appIcon);
        UnloadImage(appIcon);

        _audio = new AudioManager();
        _renderer = new Renderer();

        _highScore = HighScoreStorage.Load(_selectedMode);
        _world.Reset(_selectedMode);
    }

    public void HandleEvents()
    {
        if (IsKeyPressed(KeyboardKey.F11)) ToggleBorderlessWindowed();
        if (IsKeyPressed(KeyboardKey.V)) _audio.ToggleMute();

        if (_state == GameState.Menu)
        {
            if (IsKeyPressed(KeyboardKey.Tab))
            {
                _selectedMode = _selectedMode == GameMode.Wrap ? GameMode.Walls : GameMode.Wrap;
                _highScore = HighScoreStorage.Load(_selectedMode);
            }
            if (IsKeyPressed(KeyboardKey.Enter) || IsKeyPressed(KeyboardKey.Space))
            {
                StartNewRun();
            }
            if (IsKeyPressed(KeyboardKey.Escape))
            {
                _exitRequested = true;
            }
        }
        else if (_state == GameState.Playing)
        {
            if (IsKeyPressed(KeyboardKey.Escape) || IsKeyPressed(KeyboardKey.P))
            {
                _state = GameState.Paused;
                _audio.PauseMusic();
                return;
            }

            if (IsKeyPressed(KeyboardKey.A) || IsKeyPressed(KeyboardKey.Left)) _world.QueueDirection(Direction.Left);
            if (IsKeyPressed(KeyboardKey.D) || IsKeyPressed(KeyboardKey.Right)) _world.QueueDirection(Direction.Right);
            if (IsKeyPressed(KeyboardKey.W) || IsKeyPressed(KeyboardKey.Up)) _world.QueueDirection(Direction.Up);
            if (IsKeyPressed(KeyboardKey.S) || IsKeyPressed(KeyboardKey.Down)) _world.QueueDirection(Direction.Down);
        }
        else if (_state == GameState.Paused)
        {
            if (IsKeyPressed(KeyboardKey.Escape) || IsKeyPressed(KeyboardKey.P) ||
                IsKeyPressed(KeyboardKey.Enter) || IsKeyPressed(KeyboardKey.Space))
            {
                _state = GameState.Playing;
                _audio.ResumeMusic();
            }
            else if (IsKeyPressed(KeyboardKey.M))
            {
                _audio.StopMusic();
                _state = GameState.Menu;
            }
        }
        else if (_state is GameState.GameOverScreen or GameState.VictoryScreen)
        {
            if (IsKeyPressed(KeyboardKey.Enter))
            {
                StartNewRun();
            }
            else if (IsKeyPressed(KeyboardKey.M) || IsKeyPressed(KeyboardKey.Escape))
            {
                _audio.StopMusic();
                _state = GameState.Menu;
            }
        }
    }

    public void Update(float deltaTime)
    {
        _audio.Update();

        if (_state == GameState.Menu)
        {
            _world.Update(deltaTime, out _);
            return;
        }

        if (_state != GameState.Playing)
        {
            if (_state is GameState.GameOverScreen or GameState.VictoryScreen)
            {
                _world.Update(deltaTime, out _);
            }
            return;
        }

        _world.Update(deltaTime, out StepEvents events);

        if (events.AteFruit || events.AteBonus)
        {
            _audio.PlayEat();
            if (_world.Score > _highScore)
            {
                _highScore = _world.Score;
                HighScoreStorage.Save(_selectedMode, _highScore);
            }
        }

        if (events.Crashed)
        {
            _audio.StopMusic();
            _audio.PlayGameOver();
            if (_world.Score > _highScore)
            {
                _highScore = _world.Score;
                HighScoreStorage.Save(_selectedMode, _highScore);
            }
            _state = GameState.GameOverScreen;
        }
        else if (events.Won)
        {
            _audio.StopMusic();
            if (_world.Score > _highScore)
            {
                _highScore = _world.Score;
                HighScoreStorage.Save(_selectedMode, _highScore);
            }
            _state = GameState.VictoryScreen;
        }
    }

    public void Draw() => _renderer.Draw(_world, _state, _selectedMode, _highScore, _audio.IsMuted);

    public bool ShouldClose() => _exitRequested || WindowShouldClose();

    private void StartNewRun()
    {
        _highScore = HighScoreStorage.Load(_selectedMode);
        _world.Reset(_selectedMode);
        _audio.StartMusic();
        _state = GameState.Playing;
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        _renderer.Dispose();
        _audio.Dispose();
        CloseWindow();
    }
}
