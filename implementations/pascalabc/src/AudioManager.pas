unit AudioManager;

interface

uses System, GameConfig, Raylib;

type
  TAudioManager = class(IDisposable)
  private
    fEatSound: TSound;
    fGameOverSound: TSound;
    fBgMusic: TMusic;
    fHasPlayedGameOver: boolean;
    fMuted: boolean;
    fDisposed: boolean;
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

  fHasPlayedGameOver := false;
  fMuted := false;
  fDisposed := false;
  SetMasterVolume(1.0);
end;

procedure TAudioManager.Update;
begin
  UpdateMusicStream(fBgMusic);
end;

procedure TAudioManager.StartMusic;
begin
  fHasPlayedGameOver := false;
  StopMusicStream(fBgMusic);
  PlayMusicStream(fBgMusic);
end;

procedure TAudioManager.PauseMusic;
begin
  PauseMusicStream(fBgMusic);
end;

procedure TAudioManager.ResumeMusic;
begin
  ResumeMusicStream(fBgMusic);
end;

procedure TAudioManager.StopMusic;
begin
  StopMusicStream(fBgMusic);
end;

procedure TAudioManager.PlayEat;
begin
  PlaySound(fEatSound);
end;

procedure TAudioManager.PlayGameOver;
begin
  if not fHasPlayedGameOver then
  begin
    PlaySound(fGameOverSound);
    fHasPlayedGameOver := true;
  end;
end;

procedure TAudioManager.ToggleMute;
begin
  fMuted := not fMuted;
  SetMasterVolume(fMuted ? 0.0 : 1.0);
end;

procedure TAudioManager.Dispose;
begin
  if fDisposed then exit;
  fDisposed := true;
  UnloadSound(fEatSound);
  UnloadSound(fGameOverSound);
  UnloadMusicStream(fBgMusic);
  CloseAudioDevice;
end;

end.
