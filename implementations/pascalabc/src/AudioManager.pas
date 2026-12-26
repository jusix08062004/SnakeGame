unit AudioManager;

interface

uses System, GameConfig, Raylib;

type
  TAudioManager = class(IDisposable)
  private
    fEatSound: TSound;
    fGameOverSound: TSound;
    fBgMusic: TMusic;
    fInitialized: boolean;
    fMusicPlaying: boolean;
    fHasPlayedGameOver: boolean;
    fMuted: boolean;
    fDisposed: boolean;

    procedure EnsureInitialized;
  public
    constructor Create;
    procedure Update;
    procedure StartMusic;
    procedure PauseMusic;
    procedure ResumeMusic;
    procedure StopMusic;
    procedure PlayEat;
    procedure PlayGameOver;
    procedure ToggleMute;
    procedure Dispose;

    property IsMuted: boolean read fMuted;
  end;

implementation

constructor TAudioManager.Create;
begin
  fInitialized := false;
  fMusicPlaying := false;
  fHasPlayedGameOver := false;
  fMuted := false;
  fDisposed := false;
end;

procedure TAudioManager.EnsureInitialized;
begin
  if fInitialized or fDisposed then exit;
  fInitialized := true;

  InitAudioDevice;

  var eatBytes := LoadEmbeddedResource('eat.wav');
  var eatWave := LoadWaveFromMemory('.wav', eatBytes, eatBytes.Length);
  fEatSound := LoadSoundFromWave(eatWave);
  UnloadWave(eatWave);

  var goBytes := LoadEmbeddedResource('gameover.wav');
  var goWave := LoadWaveFromMemory('.wav', goBytes, goBytes.Length);
  fGameOverSound := LoadSoundFromWave(goWave);
  UnloadWave(goWave);

  var bgBytes := LoadEmbeddedResource('background.mp3');
  fBgMusic := LoadMusicStreamFromMemory('.mp3', bgBytes, bgBytes.Length);
  fBgMusic.looping := 1;

  SetMasterVolume(fMuted ? 0.0 : 1.0);
end;

procedure TAudioManager.Update;
begin
  if fInitialized and fMusicPlaying then
    UpdateMusicStream(fBgMusic);
end;

procedure TAudioManager.StartMusic;
begin
  EnsureInitialized;
  fHasPlayedGameOver := false;
  StopMusicStream(fBgMusic);
  PlayMusicStream(fBgMusic);
  fMusicPlaying := true;
end;

procedure TAudioManager.PauseMusic;
begin
  if not fInitialized then exit;
  PauseMusicStream(fBgMusic);
  fMusicPlaying := false;
end;

procedure TAudioManager.ResumeMusic;
begin
  if not fInitialized then exit;
  ResumeMusicStream(fBgMusic);
  fMusicPlaying := true;
end;

procedure TAudioManager.StopMusic;
begin
  if not fInitialized then exit;
  StopMusicStream(fBgMusic);
  fMusicPlaying := false;
end;

procedure TAudioManager.PlayEat;
begin
  if fInitialized then PlaySound(fEatSound);
end;

procedure TAudioManager.PlayGameOver;
begin
  if (not fInitialized) or fHasPlayedGameOver then exit;
  PlaySound(fGameOverSound);
  fHasPlayedGameOver := true;
end;

procedure TAudioManager.ToggleMute;
begin
  fMuted := not fMuted;
  if fInitialized then SetMasterVolume(fMuted ? 0.0 : 1.0);
end;

procedure TAudioManager.Dispose;
begin
  if fDisposed then exit;
  fDisposed := true;
  if not fInitialized then exit;
  UnloadSound(fEatSound);
  UnloadSound(fGameOverSound);
  UnloadMusicStream(fBgMusic);
  CloseAudioDevice;
end;

end.
