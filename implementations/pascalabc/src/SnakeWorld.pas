unit SnakeWorld;

interface

uses System, System.Collections.Generic, GameConfig, Raylib;

type
  /// Pure game simulation: snake movement, 2-slot input queue, food, particles, and collisions.
  TSnakeWorld = class
  private
    fTail: List<TSnakeSegment>;
    fParticles: List<TParticle>;
    fPopups: List<TFloatingText>;
    fInputQueue: array[0..1] of TDirection;
    fInputCount: integer;

    fHead: TSnakeSegment;
    fFruit: TFoodPoint;
    fBonusFruit: TFoodPoint;
    fBonusActive: boolean;
    fBonusTimer: single;
    fBonusSpawnTimer: single;

    fDir: TDirection;
    fMode: TGameMode;
    fScore: integer;
    fGameOver: boolean;
    fVictory: boolean;
    fMoveTimer: single;
    fShakeTimer: single;
    fElapsedTime: single;

    class function IsOpposite(a, b: TDirection): boolean;
    function TrySpawnOnFreeCell(var point: TFoodPoint; excludeFruit: boolean): boolean;
    procedure SpawnBurst(cellX, cellY: integer; r, g, b: byte; count: integer);
    procedure SpawnPopup(cellX, cellY, points: integer; isBonus: boolean);
  public
    constructor Create;
    procedure Reset(mode: TGameMode);
    procedure QueueDirection(nextDir: TDirection);
    procedure Update(dt: single; var events: TStepEvents);
    function MoveInterval: single;
    function SpeedPercent: single;

    property Mode: TGameMode read fMode;
    property Head: TSnakeSegment read fHead;
    property Tail: List<TSnakeSegment> read fTail;
    property Fruit: TFoodPoint read fFruit;
    property BonusFruit: TFoodPoint read fBonusFruit;
    property IsBonusActive: boolean read fBonusActive;
    property BonusTimer: single read fBonusTimer;
    property Score: integer read fScore;
    property IsGameOver: boolean read fGameOver;
    property IsVictory: boolean read fVictory;
    property ShakeTimer: single read fShakeTimer;
    property ElapsedTime: single read fElapsedTime;
    property Particles: List<TParticle> read fParticles;
    property Popups: List<TFloatingText> read fPopups;
  end;

implementation

constructor TSnakeWorld.Create;
begin
  fTail := new List<TSnakeSegment>;
  fParticles := new List<TParticle>;
  fPopups := new List<TFloatingText>;
  Reset(gmWrap);
end;

class function TSnakeWorld.IsOpposite(a, b: TDirection): boolean;
begin
  Result := ((a = dirLeft) and (b = dirRight)) or
            ((a = dirRight) and (b = dirLeft)) or
            ((a = dirUp) and (b = dirDown)) or
            ((a = dirDown) and (b = dirUp));
end;

procedure TSnakeWorld.Reset(mode: TGameMode);
begin
  fMode := mode;
  fGameOver := false;
  fVictory := false;
  fDir := dirStop;
  fInputCount := 0;
  fScore := 0;
  fMoveTimer := 0.0;
  fShakeTimer := 0.0;
  fElapsedTime := 0.0;

  fHead.x := CELL_COUNT div 2;
  fHead.y := CELL_COUNT div 2;
  fHead.dir := dirStop;

  fTail.Clear;
  var firstTail: TSnakeSegment;
  firstTail.x := fHead.x;
  firstTail.y := fHead.y + 1;
  firstTail.dir := dirUp;
  fTail.Add(firstTail);

  fBonusActive := false;
  fBonusTimer := 0.0;
  fBonusSpawnTimer := GetRandomValue(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC);

  fParticles.Clear;
  fPopups.Clear;

  if not TrySpawnOnFreeCell(fFruit, false) then
    fVictory := true;
end;

procedure TSnakeWorld.QueueDirection(nextDir: TDirection);
begin
  if (nextDir = dirStop) or fGameOver or fVictory then exit;
  if fInputCount >= 2 then exit;

  var refDir := fInputCount > 0 ? fInputQueue[fInputCount - 1] : fDir;

  // Tail starts directly below the head at (head.x, head.y + 1), so disallow Down on first move.
  if (refDir = dirStop) and (nextDir = dirDown) then exit;
  if (nextDir = refDir) or IsOpposite(nextDir, refDir) then exit;

  fInputQueue[fInputCount] := nextDir;
  fInputCount += 1;
end;

function TSnakeWorld.MoveInterval: single;
begin
  Result := Math.Max(single(MIN_MOVE_INTERVAL), single(BASE_MOVE_INTERVAL - fScore * SPEED_STEP_PER_POINT));
end;

function TSnakeWorld.SpeedPercent: single;
begin
  var t := 1.0 - (MoveInterval - MIN_MOVE_INTERVAL) / (BASE_MOVE_INTERVAL - MIN_MOVE_INTERVAL);
  if t < 0.0 then t := 0.0;
  if t > 1.0 then t := 1.0;
  Result := t * 100.0;
end;

function TSnakeWorld.TrySpawnOnFreeCell(var point: TFoodPoint; excludeFruit: boolean): boolean;
begin
  var freeCells := new List<TFoodPoint>(MAX_CELLS);
  for var y := 0 to CELL_COUNT - 1 do
    for var x := 0 to CELL_COUNT - 1 do
    begin
      if (fHead.x = x) and (fHead.y = y) then continue;
      if excludeFruit and (fFruit.x = x) and (fFruit.y = y) then continue;

      var occupied := false;
      for var i := 0 to fTail.Count - 1 do
        if (fTail[i].x = x) and (fTail[i].y = y) then
        begin
          occupied := true;
          break;
        end;

      if not occupied then
      begin
        var fp: TFoodPoint;
        fp.x := x;
        fp.y := y;
        freeCells.Add(fp);
      end;
    end;

  if freeCells.Count = 0 then
  begin
    Result := false;
    exit;
  end;

  point := freeCells[GetRandomValue(0, freeCells.Count - 1)];
  Result := true;
end;

procedure TSnakeWorld.SpawnBurst(cellX, cellY: integer; r, g, b: byte; count: integer);
begin
  var cx := (cellX + 0.5) * CELL_SIZE;
  var cy := (cellY + 0.5) * CELL_SIZE;
  for var i := 1 to count do
  begin
    var ang := GetRandomValue(0, 6283) / 1000.0;
    var spd := single(GetRandomValue(45, 145));
    var life := GetRandomValue(28, 52) / 100.0;
    var rad := GetRandomValue(22, 45) / 10.0;
    var p: TParticle;
    p.x := cx;
    p.y := cy;
    p.vx := single(Math.Cos(ang)) * spd;
    p.vy := single(Math.Sin(ang)) * spd;
    p.life := life;
    p.maxLife := life;
    p.radius := rad;
    p.r := r;
    p.g := g;
    p.b := b;
    fParticles.Add(p);
  end;
end;

procedure TSnakeWorld.SpawnPopup(cellX, cellY, points: integer; isBonus: boolean);
begin
  var ft: TFloatingText;
  ft.x := (cellX + 0.5) * CELL_SIZE;
  ft.y := cellY * CELL_SIZE;
  ft.life := 0.75;
  ft.maxLife := 0.75;
  ft.points := points;
  ft.isBonus := isBonus;
  fPopups.Add(ft);
end;

procedure TSnakeWorld.Update(dt: single; var events: TStepEvents);
begin
  events.ateFruit := false;
  events.ateBonus := false;
  events.crashed := false;
  events.won := false;

  fElapsedTime += dt;
  if fShakeTimer > 0.0 then
    fShakeTimer := Math.Max(0.0, fShakeTimer - dt);

  for var i := fParticles.Count - 1 downto 0 do
  begin
    var p := fParticles[i];
    p.x += p.vx * dt;
    p.y += p.vy * dt;
    p.vx *= 0.94;
    p.vy *= 0.94;
    p.life -= dt;
    if p.life <= 0.0 then fParticles.RemoveAt(i)
    else fParticles[i] := p;
  end;

  for var i := fPopups.Count - 1 downto 0 do
  begin
    var ft := fPopups[i];
    ft.y -= 28.0 * dt;
    ft.life -= dt;
    if ft.life <= 0.0 then fPopups.RemoveAt(i)
    else fPopups[i] := ft;
  end;

  if fGameOver or fVictory then exit;
  if (fDir = dirStop) and (fInputCount = 0) then exit;

  if fDir <> dirStop then
  begin
    if not fBonusActive then
    begin
      fBonusSpawnTimer -= dt;
      if fBonusSpawnTimer <= 0.0 then
      begin
        if TrySpawnOnFreeCell(fBonusFruit, true) then
        begin
          fBonusActive := true;
          fBonusTimer := BONUS_LIFETIME_SEC;
        end
        else
          fBonusSpawnTimer := GetRandomValue(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC);
      end;
    end
    else
    begin
      fBonusTimer -= dt;
      if fBonusTimer <= 0.0 then
      begin
        fBonusActive := false;
        fBonusSpawnTimer := GetRandomValue(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC);
      end;
    end;
  end;

  fMoveTimer += dt;
  if (fDir <> dirStop) and (fMoveTimer < MoveInterval) then exit;
  fMoveTimer := 0.0;

  if fInputCount > 0 then
  begin
    fDir := fInputQueue[0];
    if fInputCount > 1 then
      fInputQueue[0] := fInputQueue[1];
    fInputCount -= 1;
  end;

  if fDir = dirStop then exit;

  var nextX := fHead.x;
  var nextY := fHead.y;
  case fDir of
    dirLeft:  nextX -= 1;
    dirRight: nextX += 1;
    dirUp:    nextY -= 1;
    dirDown:  nextY += 1;
  end;

  if fMode = gmWrap then
  begin
    if nextX < 0 then nextX := CELL_COUNT - 1
    else if nextX >= CELL_COUNT then nextX := 0;
    if nextY < 0 then nextY := CELL_COUNT - 1
    else if nextY >= CELL_COUNT then nextY := 0;
  end
  else
  begin
    if (nextX < 0) or (nextX >= CELL_COUNT) or (nextY < 0) or (nextY >= CELL_COUNT) then
    begin
      fGameOver := true;
      fShakeTimer := 0.28;
      events.crashed := true;
      SpawnBurst(fHead.x, fHead.y, 235, 70, 70, 18);
      exit;
    end;
  end;

  var ateFruit := (nextX = fFruit.x) and (nextY = fFruit.y);
  var ateBonus := fBonusActive and (nextX = fBonusFruit.x) and (nextY = fBonusFruit.y);
  var growing := ateFruit or ateBonus;

  fHead.dir := fDir;
  var prevTailEnd := fTail.Count > 0 ? fTail[fTail.Count - 1] : fHead;
  var carry := fHead;
  for var i := 0 to fTail.Count - 1 do
  begin
    var tmp := fTail[i];
    fTail[i] := carry;
    carry := tmp;
  end;
  if growing then
    fTail.Add(prevTailEnd);

  fHead.x := nextX;
  fHead.y := nextY;

  for var i := 0 to fTail.Count - 1 do
    if (fTail[i].x = fHead.x) and (fTail[i].y = fHead.y) then
    begin
      fGameOver := true;
      fShakeTimer := 0.28;
      events.crashed := true;
      SpawnBurst(fHead.x, fHead.y, 235, 70, 70, 18);
      exit;
    end;

  if ateFruit then
  begin
    fScore += REGULAR_FRUIT_POINTS;
    events.ateFruit := true;
    SpawnBurst(fFruit.x, fFruit.y, 230, 55, 65, 14);
    SpawnPopup(fFruit.x, fFruit.y, REGULAR_FRUIT_POINTS, false);
    if not TrySpawnOnFreeCell(fFruit, fBonusActive) then
    begin
      fVictory := true;
      events.won := true;
      exit;
    end;
  end;

  if ateBonus then
  begin
    fScore += BONUS_FRUIT_POINTS;
    events.ateBonus := true;
    fBonusActive := false;
    fBonusSpawnTimer := GetRandomValue(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC);
    SpawnBurst(fBonusFruit.x, fBonusFruit.y, 255, 210, 60, 22);
    SpawnPopup(fBonusFruit.x, fBonusFruit.y, BONUS_FRUIT_POINTS, true);
  end;
end;

end.
