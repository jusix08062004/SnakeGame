unit Renderer;

interface

uses System, GameConfig, SnakeWorld, Raylib;

type
  TRenderer = class(IDisposable)
  private
    fCanvas: TRenderTexture2D;
    fMenuBgTex: TRenderTexture2D;
    fBoardBgTex: TRenderTexture2D;
    fSpriteSheet: TTexture2D;
    fHeadSource, fHeadDeadSource, fBodyStraightSource, fBodyTailSource, fFruitSource: TRectangle;
    fBodyCornerTL, fBodyCornerTR, fBodyCornerBL, fBodyCornerBR: TRectangle;
    fDisposed: boolean;

    procedure DrawMenu(menuMode: TGameMode; highScore: integer; muted: boolean; time: single);
    procedure DrawBoardAndWorld(world: TSnakeWorld; state: TGameState; highScore: integer; muted: boolean);
    procedure DrawOverlay(state: TGameState; score, highScore: integer);
  public
    constructor Create;
    procedure Draw(world: TSnakeWorld; state: TGameState; menuMode: TGameMode; highScore: integer; muted: boolean);
    procedure Dispose;
  end;

implementation

constructor TRenderer.Create;
begin
  var bodyBytes := LoadEmbeddedResource('snake_body.png');
  var bodyImg := LoadImageFromMemory('.png', bodyBytes, bodyBytes.Length);
  fSpriteSheet := LoadTextureFromImage(bodyImg);
  SetTextureFilter(fSpriteSheet, TEXTURE_FILTER_BILINEAR);
  UnloadImage(bodyImg);

  fCanvas := LoadRenderTexture(GAME_WIDTH, GAME_HEIGHT);
  SetTextureFilter(fCanvas.texture, TEXTURE_FILTER_BILINEAR);

  fMenuBgTex := LoadRenderTexture(GAME_WIDTH, GAME_HEIGHT);
  BeginTextureMode(fMenuBgTex);
  var y := 0;
  while y < GAME_HEIGHT do
  begin
    var g := byte(18 + y * 34 div GAME_HEIGHT);
    DrawRectangle(0, y, GAME_WIDTH, 4, MakeColor(10, g, 18));
    y += 4;
  end;
  EndTextureMode;

  fBoardBgTex := LoadRenderTexture(BOARD_SIZE, BOARD_SIZE);
  BeginTextureMode(fBoardBgTex);
  ClearBackground(MakeColor(38, 114, 56));
  var light := MakeColor(46, 132, 66);
  for var row := 0 to CELL_COUNT - 1 do
    for var col := 0 to CELL_COUNT - 1 do
      if (row + col) mod 2 <> 0 then
        DrawRectangle(col * CELL_SIZE, row * CELL_SIZE, CELL_SIZE, CELL_SIZE, light);
  EndTextureMode;

  var stride := fSpriteSheet.width / 3.0;
  var pad := stride * (8.0 / 144.0);
  var tile := stride - 2.0 * pad;
  fHeadSource         := MakeRect(0.0 * stride + pad, 0.0 * stride + pad, tile, tile);
  fBodyCornerTL       := MakeRect(1.0 * stride + pad, 0.0 * stride + pad, tile, tile);
  fBodyCornerTR       := MakeRect(2.0 * stride + pad, 0.0 * stride + pad, tile, tile);
  fHeadDeadSource     := MakeRect(0.0 * stride + pad, 1.0 * stride + pad, tile, tile);
  fBodyCornerBL       := MakeRect(1.0 * stride + pad, 1.0 * stride + pad, tile, tile);
  fBodyCornerBR       := MakeRect(2.0 * stride + pad, 1.0 * stride + pad, tile, tile);
  fFruitSource        := MakeRect(0.0 * stride + pad, 2.0 * stride + pad, tile, tile);
  fBodyTailSource     := MakeRect(1.0 * stride + pad, 2.0 * stride + pad, tile, tile);
  fBodyStraightSource := MakeRect(2.0 * stride + pad, 2.0 * stride + pad, tile, tile);

  fDisposed := false;
end;

procedure TRenderer.Draw(world: TSnakeWorld; state: TGameState; menuMode: TGameMode; highScore: integer; muted: boolean);
begin
  BeginTextureMode(fCanvas);
  ClearBackground(ColorDarkGray);

  if state = gsMenu then
    DrawMenu(menuMode, highScore, muted, world.ElapsedTime)
  else
  begin
    DrawBoardAndWorld(world, state, highScore, muted);
    if (state = gsPaused) or (state = gsGameOverScreen) or (state = gsVictoryScreen) then
      DrawOverlay(state, world.Score, highScore);
  end;

  EndTextureMode;

  BeginDrawing;
  ClearBackground(ColorBlack);

  var scaleX := single(GetScreenWidth) / GAME_WIDTH;
  var scaleY := single(GetScreenHeight) / GAME_HEIGHT;
  var scale := Math.Min(scaleX, scaleY);
  var destW := GAME_WIDTH * scale;
  var destH := GAME_HEIGHT * scale;
  var offsetX := (GetScreenWidth - destW) * 0.5;
  var offsetY := (GetScreenHeight - destH) * 0.5;

  var src := MakeRect(0.0, 0.0, fCanvas.texture.width, -fCanvas.texture.height);
  var dest := MakeRect(offsetX, offsetY, destW, destH);
  DrawTexturePro(fCanvas.texture, src, dest, MakeVec2(0.0, 0.0), 0.0, ColorWhite);

  EndDrawing;
end;

procedure TRenderer.DrawMenu(menuMode: TGameMode; highScore: integer; muted: boolean; time: single);
begin
  DrawTextureRec(fMenuBgTex.texture, MakeRect(0.0, 0.0, GAME_WIDTH, -GAME_HEIGHT), MakeVec2(0.0, 0.0), ColorWhite);

  var bob := single(Math.Sin(time * 2.5)) * 4.0;
  var decoDst := MakeRect(BOARD_SIZE * 0.5 - 36.0, 95.0 + bob, 72.0, 72.0);
  DrawTexturePro(fSpriteSheet, fHeadSource, decoDst, MakeVec2(0.0, 0.0), 0.0, ColorWhite);

  var title := 'PASCALABC SNAKE GAME';
  DrawText(title, (BOARD_SIZE - MeasureText(title, 34)) div 2, 190, 34, ColorGreen);

  var startPrompt := 'Press [ENTER] to Start';
  var pulse := byte(190 + 65 * Math.Sin(time * 4.0));
  DrawText(startPrompt, (BOARD_SIZE - MeasureText(startPrompt, 22)) div 2, 265, 22, MakeColor(245, 245, 245, pulse));

  var modeText := menuMode = gmWrap ? '[TAB] Mode: WRAP (No Walls)' : '[TAB] Mode: WALLS (Classic)';
  var modeColor := menuMode = gmWrap ? ColorSkyBlue : ColorOrange;
  DrawText(modeText, (BOARD_SIZE - MeasureText(modeText, 20)) div 2, 320, 20, modeColor);

  var hsText := $'HIGH SCORE: {highScore:D4}';
  DrawText(hsText, (BOARD_SIZE - MeasureText(hsText, 22)) div 2, 375, 22, ColorGold);

  var authorText := 'v1.2.0  |  by JusiX (@jusix08062004)';
  DrawText(authorText, (BOARD_SIZE - MeasureText(authorText, 17)) div 2, 430, 17, MakeColor(135, 195, 150));

  var controls := 'WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute';
  DrawText(controls, (BOARD_SIZE - MeasureText(controls, 16)) div 2, 540, 16, ColorLightGray);

  var audStr := muted ? 'MUTED' : 'ON';
  var footer := $'[F11] Fullscreen   |   Audio: {audStr}   |   [ESC] Exit';
  DrawText(footer, (BOARD_SIZE - MeasureText(footer, 15)) div 2, 575, 15, ColorGray);
end;

procedure TRenderer.DrawBoardAndWorld(world: TSnakeWorld; state: TGameState; highScore: integer; muted: boolean);
begin
  var shakeX: single := 0.0;
  var shakeY: single := 0.0;
  if world.ShakeTimer > 0.0 then
  begin
    var mag := (world.ShakeTimer / 0.28) * 6.0;
    shakeX := single(Math.Sin(world.ElapsedTime * 75.0)) * mag;
    shakeY := single(Math.Cos(world.ElapsedTime * 63.0)) * mag;
  end;

  DrawTextureRec(fBoardBgTex.texture, MakeRect(0.0, 0.0, BOARD_SIZE, -BOARD_SIZE), MakeVec2(shakeX, shakeY), ColorWhite);

  if world.Mode = gmWalls then
    DrawRectangleLinesEx(MakeRect(shakeX, shakeY, BOARD_SIZE, BOARD_SIZE), 4.0, MakeColor(220, 75, 55, 220));

  var fruit := world.Fruit;
  var fruitPulse := 1.0 + 0.06 * single(Math.Sin(world.ElapsedTime * 5.0));
  var fruitSize := CELL_SIZE * fruitPulse;
  var destFruit := MakeRect(
    fruit.x * CELL_SIZE + CELL_SIZE * 0.5 + shakeX,
    fruit.y * CELL_SIZE + CELL_SIZE * 0.5 + shakeY,
    fruitSize,
    fruitSize);
  DrawTexturePro(fSpriteSheet, fFruitSource, destFruit, MakeVec2(fruitSize * 0.5, fruitSize * 0.5), 0.0, ColorWhite);

  if world.IsBonusActive then
  begin
    var bonus := world.BonusFruit;
    var bPulse := 1.05 + 0.10 * single(Math.Sin(world.ElapsedTime * 9.0));
    var bSize := CELL_SIZE * bPulse;
    var alpha := world.BonusTimer < 2.0 ? (0.45 + 0.55 * single(Math.Sin(world.BonusTimer * 14.0))) : 1.0;
    var cx := bonus.x * CELL_SIZE + CELL_SIZE * 0.5 + shakeX;
    var cy := bonus.y * CELL_SIZE + CELL_SIZE * 0.5 + shakeY;

    DrawCircle(Trunc(cx), Trunc(cy), CELL_SIZE * 0.55, Fade(ColorGold, 0.28 * alpha));
    DrawTexturePro(fSpriteSheet, fFruitSource, MakeRect(cx, cy, bSize, bSize),
      MakeVec2(bSize * 0.5, bSize * 0.5), 0.0, Fade(ColorGold, alpha));

    var ratio := world.BonusTimer / BONUS_LIFETIME_SEC;
    if ratio < 0.0 then ratio := 0.0;
    if ratio > 1.0 then ratio := 1.0;
    DrawRectangle(
      bonus.x * CELL_SIZE + 3 + Trunc(shakeX),
      bonus.y * CELL_SIZE + CELL_SIZE - 4 + Trunc(shakeY),
      Trunc((CELL_SIZE - 6) * ratio),
      3,
      ColorGold);
  end;

  var tail := world.Tail;
  for var i := 0 to tail.Count - 1 do
  begin
    var destRec := MakeRect(
      tail[i].x * CELL_SIZE + CELL_SIZE * 0.5 + shakeX,
      tail[i].y * CELL_SIZE + CELL_SIZE * 0.5 + shakeY,
      CELL_SIZE,
      CELL_SIZE);
    var origin := MakeVec2(CELL_SIZE * 0.5, CELL_SIZE * 0.5);

    var currentDir := tail[i].dir;
    var nextDir := i = tail.Count - 1 ? currentDir : tail[i + 1].dir;
    var currentSource := fBodyStraightSource;
    var rotation: single := 0.0;

    if i = tail.Count - 1 then
    begin
      currentSource := fBodyTailSource;
      case currentDir of
        dirUp:    rotation := 0.0;
        dirDown:  rotation := 180.0;
        dirLeft:  rotation := 270.0;
        dirRight: rotation := 90.0;
      end;
    end
    else if currentDir = nextDir then
    begin
      if (currentDir = dirLeft) or (currentDir = dirRight) then rotation := 90.0;
    end
    else
    begin
      if ((nextDir = dirUp) and (currentDir = dirRight)) or ((nextDir = dirLeft) and (currentDir = dirDown)) then
        currentSource := fBodyCornerTL
      else if ((nextDir = dirUp) and (currentDir = dirLeft)) or ((nextDir = dirRight) and (currentDir = dirDown)) then
        currentSource := fBodyCornerTR
      else if ((nextDir = dirDown) and (currentDir = dirRight)) or ((nextDir = dirLeft) and (currentDir = dirUp)) then
        currentSource := fBodyCornerBL
      else if ((nextDir = dirDown) and (currentDir = dirLeft)) or ((nextDir = dirRight) and (currentDir = dirUp)) then
        currentSource := fBodyCornerBR;
    end;

    DrawTexturePro(fSpriteSheet, currentSource, destRec, origin, rotation, ColorWhite);
  end;

  var head := world.Head;
  var headAngle: single := 0.0;
  case head.dir of
    dirUp:    headAngle := 0.0;
    dirRight: headAngle := 90.0;
    dirDown:  headAngle := 180.0;
    dirLeft:  headAngle := 270.0;
  end;
  var destHead := MakeRect(
    head.x * CELL_SIZE + CELL_SIZE * 0.5 + shakeX,
    head.y * CELL_SIZE + CELL_SIZE * 0.5 + shakeY,
    CELL_SIZE,
    CELL_SIZE);
  var headOrigin := MakeVec2(CELL_SIZE * 0.5, CELL_SIZE * 0.5);
  var currentHeadSrc := state = gsGameOverScreen ? fHeadDeadSource : fHeadSource;
  DrawTexturePro(fSpriteSheet, currentHeadSrc, destHead, headOrigin, headAngle + 180.0, ColorWhite);

  for var i := 0 to world.Particles.Count - 1 do
  begin
    var p := world.Particles[i];
    var a := p.life / p.maxLife;
    if a < 0.0 then a := 0.0;
    if a > 1.0 then a := 1.0;
    DrawCircle(Trunc(p.x + shakeX), Trunc(p.y + shakeY), p.radius * a, MakeColor(p.r, p.g, p.b, byte(255 * a)));
  end;

  for var i := 0 to world.Popups.Count - 1 do
  begin
    var ft := world.Popups[i];
    var a := ft.life / ft.maxLife;
    if a < 0.0 then a := 0.0;
    if a > 1.0 then a := 1.0;
    var c := ft.isBonus ? ColorGold : ColorRayWhite;
    c.a := byte(255 * a);
    var txt := $'+{ft.points}';
    var tw := MeasureText(txt, 18);
    DrawText(txt, Trunc(ft.x - tw * 0.5 + shakeX), Trunc(ft.y + shakeY), 18, c);
  end;

  DrawRectangle(0, BOARD_SIZE, GAME_WIDTH, HUD_HEIGHT, MakeColor(14, 18, 22));
  DrawLine(0, BOARD_SIZE, GAME_WIDTH, BOARD_SIZE, MakeColor(45, 70, 55));
  DrawText($'SCORE: {world.Score:D4}', 14, BOARD_SIZE + 10, 20, ColorRayWhite);
  var spdInt := Trunc(world.SpeedPercent);
  DrawText($'SPD: {spdInt}%', 170, BOARD_SIZE + 10, 20, ColorGreen);
  DrawText($'BEST: {highScore:D4}', 290, BOARD_SIZE + 10, 20, ColorGold);

  var modeBadge := world.Mode = gmWrap ? 'WRAP' : 'WALL';
  DrawText(modeBadge, 445, BOARD_SIZE + 11, 18, world.Mode = gmWrap ? ColorSkyBlue : ColorOrange);
  DrawText(muted ? '[MUTE]' : '[SND]', 512, BOARD_SIZE + 11, 18, muted ? ColorRed : ColorLightGray);
end;

procedure TRenderer.DrawOverlay(state: TGameState; score, highScore: integer);
begin
  DrawRectangle(0, 0, BOARD_SIZE, BOARD_SIZE, Fade(ColorBlack, 0.65));

  if state = gsPaused then
  begin
    var title := 'PAUSED';
    DrawText(title, (BOARD_SIZE - MeasureText(title, 38)) div 2, BOARD_SIZE div 2 - 50, 38, ColorRayWhite);
    var sub1 := '[ENTER / P / SPACE] Resume';
    DrawText(sub1, (BOARD_SIZE - MeasureText(sub1, 20)) div 2, BOARD_SIZE div 2 + 10, 20, ColorLightGray);
    var sub2 := '[M] Main Menu';
    DrawText(sub2, (BOARD_SIZE - MeasureText(sub2, 20)) div 2, BOARD_SIZE div 2 + 42, 20, ColorGray);
    exit;
  end;

  var isWin := state = gsVictoryScreen;
  var endTitle := isWin ? 'YOU WIN!' : 'GAME OVER';
  var titleColor := isWin ? ColorGold : ColorRed;
  DrawText(endTitle, (BOARD_SIZE - MeasureText(endTitle, 40)) div 2, BOARD_SIZE div 2 - 65, 40, titleColor);

  var scText := $'SCORE: {score}   |   BEST: {highScore}';
  DrawText(scText, (BOARD_SIZE - MeasureText(scText, 22)) div 2, BOARD_SIZE div 2 - 10, 22, ColorRayWhite);

  var p1 := '[ENTER] Play Again';
  DrawText(p1, (BOARD_SIZE - MeasureText(p1, 20)) div 2, BOARD_SIZE div 2 + 35, 20, ColorGreen);
  var p2 := '[M / ESC] Main Menu';
  DrawText(p2, (BOARD_SIZE - MeasureText(p2, 20)) div 2, BOARD_SIZE div 2 + 68, 20, ColorLightGray);
end;

procedure TRenderer.Dispose;
begin
  if fDisposed then exit;
  fDisposed := true;
  UnloadRenderTexture(fMenuBgTex);
  UnloadRenderTexture(fBoardBgTex);
  UnloadRenderTexture(fCanvas);
  UnloadTexture(fSpriteSheet);
end;

end.
