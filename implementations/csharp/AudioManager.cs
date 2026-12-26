using Raylib_cs;
using static Raylib_cs.Raylib;

namespace SnakeGame_C_Sharp;

/// <summary>
/// Manages embedded audio resources, music playback, and mute state.
/// </summary>
internal sealed class AudioManager : IDisposable
{
    private readonly Sound _eatSound;
    private readonly Sound _gameOverSound;
    private Music _bgMusic;
    private bool _hasPlayedGameOver;
    private bool _disposed;

    public bool IsMuted { get; private set; }

    public AudioManager()
    {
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

        SetMasterVolume(1.0f);
    }

    public void Update() => UpdateMusicStream(_bgMusic);

    public void StartMusic()
    {
        _hasPlayedGameOver = false;
        StopMusicStream(_bgMusic);
        PlayMusicStream(_bgMusic);
    }

    public void PauseMusic() => PauseMusicStream(_bgMusic);
    public void ResumeMusic() => ResumeMusicStream(_bgMusic);
    public void StopMusic() => StopMusicStream(_bgMusic);
    public void PlayEat() => PlaySound(_eatSound);

    public void PlayGameOver()
    {
        if (!_hasPlayedGameOver)
        {
            PlaySound(_gameOverSound);
            _hasPlayedGameOver = true;
        }
    }

    public void ToggleMute()
    {
        IsMuted = !IsMuted;
        SetMasterVolume(IsMuted ? 0.0f : 1.0f);
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        UnloadSound(_eatSound);
        UnloadSound(_gameOverSound);
        UnloadMusicStream(_bgMusic);
        CloseAudioDevice();
    }
}
