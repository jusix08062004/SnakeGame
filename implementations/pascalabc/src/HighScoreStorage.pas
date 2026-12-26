unit HighScoreStorage;

interface

uses System, System.IO, GameConfig;

type
  THighScoreStorage = static class
  private
    static function GetScorePath(mode: TGameMode): string;
  public
    static function Load(mode: TGameMode): integer;
    static procedure Save(mode: TGameMode; score: integer);
  end;

implementation

static function THighScoreStorage.GetScorePath(mode: TGameMode): string;
begin
  var fileName := mode = gmWrap ? 'highscore.txt' : 'highscore_walls.txt';
  Result := Path.Combine(AppDomain.CurrentDomain.BaseDirectory, fileName);
end;

static function THighScoreStorage.Load(mode: TGameMode): integer;
begin
  Result := 0;
  try
    var path := GetScorePath(mode);
    if not System.IO.File.Exists(path) then exit;
    var raw := System.IO.File.ReadAllText(path).Trim;
    var parsed: integer;
    if integer.TryParse(raw, parsed) and (parsed >= 0) then
      Result := parsed;
  except
    Result := 0;
  end;
end;

static procedure THighScoreStorage.Save(mode: TGameMode; score: integer);
begin
  if score < 0 then exit;
  try
    System.IO.File.WriteAllText(GetScorePath(mode), score.ToString);
  except
    // Ignore non-fatal file I/O errors during gameplay.
  end;
end;

end.
