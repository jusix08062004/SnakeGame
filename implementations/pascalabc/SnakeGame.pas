{$apptype windows}
{$platformtarget x64}
{$mainresource 'resources\app.res'}
{$resource 'resources\snake_body.png'}
{$resource 'resources\snake.png'}
{$resource 'resources\eat.wav'}
{$resource 'resources\gameover.wav'}
{$resource 'resources\background.mp3'}

uses
  System,
  Raylib in 'src\Raylib.pas',
  GameConfig in 'src\GameConfig.pas',
  HighScoreStorage in 'src\HighScoreStorage.pas',
  SnakeWorld in 'src\SnakeWorld.pas',
  AudioManager in 'src\AudioManager.pas',
  Renderer in 'src\Renderer.pas';

type
  TSnakeGame = class(IDisposable)
  private
    fAudio: TAudioManager;
    fRenderer: TRenderer;
    fWorld: TSnakeWorld;
    fState: TGameState;
    fSelectedMode: TGameMode;
    fHighScore: integer;
    fExitRequested: boolean;
    fDisposed: boolean;

    procedure StartNewRun;
  public
    constructor Create;
    procedure HandleEvents;
    procedure Update(dt: single);
    procedure Draw;
    function ShouldClose: boolean;
    procedure Dispose;
  end;

constructor TSnakeGame.Create;
begin
  SetConfigFlags(FLAG_VSYNC_HINT or FLAG_WINDOW_RESIZABLE);
  InitWindow(GAME_WIDTH, GAME_HEIGHT, 'PascalABC.NET Snake Game');
  SetTargetFPS(60);
  SetExitKey(KEY_NULL);

  var iconBytes := LoadEmbeddedResource('snake.png');
  var appIcon := LoadImageFromMemory('.png', iconBytes, iconBytes.Length);
  SetWindowIcon(appIcon);
  UnloadImage(appIcon);

  fAudio := new TAudioManager;
  fRenderer := new TRenderer;
  fWorld := new TSnakeWorld;

  fState := gsMenu;
  fSelectedMode := gmWrap;
  fExitRequested := false;
  fDisposed := false;
  fHighScore := THighScoreStorage.Load(fSelectedMode);
  fWorld.Reset(fSelectedMode);
end;

procedure TSnakeGame.StartNewRun;
begin
  fHighScore := THighScoreStorage.Load(fSelectedMode);
  fWorld.Reset(fSelectedMode);
  fAudio.StartMusic;
  fState := gsPlaying;
end;

procedure TSnakeGame.HandleEvents;
begin
  if IsKeyPressed(KEY_F11) <> 0 then ToggleBorderlessWindowed;
  if IsKeyPressed(KEY_V) <> 0 then fAudio.ToggleMute;

  if fState = gsMenu then
  begin
    if IsKeyPressed(KEY_TAB) <> 0 then
    begin
      fSelectedMode := fSelectedMode = gmWrap ? gmWalls : gmWrap;
      fHighScore := THighScoreStorage.Load(fSelectedMode);
    end;
    if (IsKeyPressed(KEY_ENTER) <> 0) or (IsKeyPressed(KEY_SPACE) <> 0) then
      StartNewRun;
    if IsKeyPressed(KEY_ESCAPE) <> 0 then
      fExitRequested := true;
  end
  else if fState = gsPlaying then
  begin
    if (IsKeyPressed(KEY_ESCAPE) <> 0) or (IsKeyPressed(KEY_P) <> 0) then
    begin
      fState := gsPaused;
      fAudio.PauseMusic;
      exit;
    end;

    if (IsKeyPressed(KEY_A) <> 0) or (IsKeyPressed(KEY_LEFT) <> 0) then fWorld.QueueDirection(dirLeft);
    if (IsKeyPressed(KEY_D) <> 0) or (IsKeyPressed(KEY_RIGHT) <> 0) then fWorld.QueueDirection(dirRight);
    if (IsKeyPressed(KEY_W) <> 0) or (IsKeyPressed(KEY_UP) <> 0) then fWorld.QueueDirection(dirUp);
    if (IsKeyPressed(KEY_S) <> 0) or (IsKeyPressed(KEY_DOWN) <> 0) then fWorld.QueueDirection(dirDown);
  end
  else if fState = gsPaused then
  begin
    if (IsKeyPressed(KEY_ESCAPE) <> 0) or (IsKeyPressed(KEY_P) <> 0) or
       (IsKeyPressed(KEY_ENTER) <> 0) or (IsKeyPressed(KEY_SPACE) <> 0) then
    begin
      fState := gsPlaying;
      fAudio.ResumeMusic;
    end
    else if IsKeyPressed(KEY_M) <> 0 then
    begin
      fAudio.StopMusic;
      fState := gsMenu;
    end;
  end
  else if (fState = gsGameOverScreen) or (fState = gsVictoryScreen) then
  begin
    if IsKeyPressed(KEY_ENTER) <> 0 then
      StartNewRun
    else if (IsKeyPressed(KEY_M) <> 0) or (IsKeyPressed(KEY_ESCAPE) <> 0) then
    begin
      fAudio.StopMusic;
      fState := gsMenu;
    end;
  end;
end;

procedure TSnakeGame.Update(dt: single);
begin
  fAudio.Update;

  var events: TStepEvents;
  if fState = gsMenu then
  begin
    fWorld.Update(dt, events);
    exit;
  end;

  if fState <> gsPlaying then
  begin
    if (fState = gsGameOverScreen) or (fState = gsVictoryScreen) then
      fWorld.Update(dt, events);
    exit;
  end;

  fWorld.Update(dt, events);

  if events.ateFruit or events.ateBonus then
  begin
    fAudio.PlayEat;
    if fWorld.Score > fHighScore then
    begin
      fHighScore := fWorld.Score;
      THighScoreStorage.Save(fSelectedMode, fHighScore);
    end;
  end;

  if events.crashed then
  begin
    fAudio.StopMusic;
    fAudio.PlayGameOver;
    if fWorld.Score > fHighScore then
    begin
      fHighScore := fWorld.Score;
      THighScoreStorage.Save(fSelectedMode, fHighScore);
    end;
    fState := gsGameOverScreen;
  end
  else if events.won then
  begin
    fAudio.StopMusic;
    if fWorld.Score > fHighScore then
    begin
      fHighScore := fWorld.Score;
      THighScoreStorage.Save(fSelectedMode, fHighScore);
    end;
    fState := gsVictoryScreen;
  end;
end;

procedure TSnakeGame.Draw;
begin
  fRenderer.Draw(fWorld, fState, fSelectedMode, fHighScore, fAudio.IsMuted);
end;

function TSnakeGame.ShouldClose: boolean;
begin
  Result := fExitRequested or (WindowShouldClose <> 0);
end;

procedure TSnakeGame.Dispose;
begin
  if fDisposed then exit;
  fDisposed := true;
  fRenderer.Dispose;
  fAudio.Dispose;
  CloseWindow;
end;

begin
  var game := new TSnakeGame;
  try
    while not game.ShouldClose do
    begin
      game.HandleEvents;
      game.Update(GetFrameTime);
      game.Draw;
    end;
  finally
    game.Dispose;
  end;
end.
