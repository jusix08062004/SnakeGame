using Raylib_cs;
using static Raylib_cs.Raylib;

namespace SnakeGame_C_Sharp;

/// <summary>
/// Manages embedded audio resources with lazy initialization so startup is instantaneous.
/// </summary>
internal sealed class AudioManager : IDisposable
{
    private Sound _eatSound;
    private Sound _gameOverSound;
    private Music _bgMusic;
    private bool _initialized;
    private bool _musicPlaying;
    private bool _hasPlayedGameOver;
    private bool _disposed;

    public bool IsMuted { get; private set; }

    public void EnsureInitialized()
    {
        if (_initialized || _disposed) return;
        _initialized = true;

        InitAudioDevice();

        byte[] eatBytes = ResourceLoader.GetResourceBytes("eat.wav");
        Wave eatWave = LoadWaveFromMemory(".wav", eatBytes);
        _eatSound = LoadSoundFromWave(eatWave);
        UnloadWave(eatWave);

        byte[] goBytes = ResourceLoader.GetResourceBytes("gameover.wav");
        Wave goWave = LoadWaveFromMemory(".wav", goBytes);
        _gameOverSound = LoadSoundFromWave(goWave);
        UnloadWave(goWave);

        byte[] bgBytes = ResourceLoader.GetResourceBytes("background.mp3");
        _bgMusic = LoadMusicStreamFromMemory(".mp3", bgBytes);
        _bgMusic.Looping = true;

        SetMasterVolume(IsMuted ? 0.0f : 1.0f);
    }

    public void Update()
    {
        if (_initialized && _musicPlaying)
        {
            UpdateMusicStream(_bgMusic);
        }
    }

    public void StartMusic()
    {
        EnsureInitialized();
        _hasPlayedGameOver = false;
        StopMusicStream(_bgMusic);
        PlayMusicStream(_bgMusic);
        _musicPlaying = true;
    }

    public void PauseMusic()
    {
        if (!_initialized) return;
        PauseMusicStream(_bgMusic);
        _musicPlaying = false;
    }

    public void ResumeMusic()
    {
        if (!_initialized) return;
        ResumeMusicStream(_bgMusic);
        _musicPlaying = true;
    }

    public void StopMusic()
    {
        if (!_initialized) return;
        StopMusicStream(_bgMusic);
        _musicPlaying = false;
    }

    public void PlayEat()
    {
        if (_initialized) PlaySound(_eatSound);
    }

    public void PlayGameOver()
    {
        if (!_initialized || _hasPlayedGameOver) return;
        PlaySound(_gameOverSound);
        _hasPlayedGameOver = true;
    }

    public void ToggleMute()
    {
        IsMuted = !IsMuted;
        if (_initialized) SetMasterVolume(IsMuted ? 0.0f : 1.0f);
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        if (!_initialized) return;
        UnloadSound(_eatSound);
        UnloadSound(_gameOverSound);
        UnloadMusicStream(_bgMusic);
        CloseAudioDevice();
    }
}
