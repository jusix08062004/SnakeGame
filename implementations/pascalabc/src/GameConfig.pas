unit GameConfig;

interface

uses System, System.IO, System.Reflection;

const
  CELL_SIZE = 30;
  CELL_COUNT = 20;
  MAX_CELLS = CELL_COUNT * CELL_COUNT;
  BOARD_SIZE = CELL_SIZE * CELL_COUNT; // 600
  HUD_HEIGHT = 40;
  GAME_WIDTH = BOARD_SIZE;
  GAME_HEIGHT = BOARD_SIZE + HUD_HEIGHT; // 640

  BASE_MOVE_INTERVAL = 0.12;
  MIN_MOVE_INTERVAL = 0.06;
  SPEED_STEP_PER_POINT = 0.0008;

  REGULAR_FRUIT_POINTS = 10;
  BONUS_FRUIT_POINTS = 30;
  BONUS_LIFETIME_SEC = 5.0;
  BONUS_MIN_DELAY_SEC = 10;
  BONUS_MAX_DELAY_SEC = 15;

type
  TDirection = (dirStop, dirLeft, dirRight, dirUp, dirDown);
  TGameState = (gsMenu, gsPlaying, gsPaused, gsGameOverScreen, gsVictoryScreen);
  TGameMode = (gmWrap, gmWalls);

  TSnakeSegment = record
    x, y: integer;
    dir: TDirection;
  end;

  TFoodPoint = record
    x, y: integer;
  end;

  TParticle = record
    x, y, vx, vy, life, maxLife, radius: single;
    r, g, b: byte;
  end;

  TFloatingText = record
    x, y, life, maxLife: single;
    points: integer;
    isBonus: boolean;
  end;

  TStepEvents = record
    ateFruit, ateBonus, crashed, won: boolean;
  end;

function LoadEmbeddedResource(fileName: string): array of byte;

implementation

function LoadEmbeddedResource(fileName: string): array of byte;
begin
  var asm := Assembly.GetExecutingAssembly;
  var stream := asm.GetManifestResourceStream(fileName);
  if stream = nil then
    raise new FileNotFoundException($'Embedded resource "{fileName}" was not found.');
  try
    var buf := new byte[stream.Length];
    var totalRead := 0;
    while totalRead < buf.Length do
    begin
      var n := stream.Read(buf, totalRead, buf.Length - totalRead);
      if n <= 0 then break;
      totalRead += n;
    end;
    Result := buf;
  finally
    stream.Dispose;
  end;
end;

end.
