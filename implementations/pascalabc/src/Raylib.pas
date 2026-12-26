unit Raylib;

interface

uses System, System.Runtime.InteropServices;

const
  RAYLIB_DLL = 'raylib.dll';

  FLAG_WINDOW_RESIZABLE = 4;
  FLAG_VSYNC_HINT       = 64;
  TEXTURE_FILTER_BILINEAR = 1;

  KEY_NULL   = 0;
  KEY_SPACE  = 32;
  KEY_A      = 65;
  KEY_D      = 68;
  KEY_M      = 77;
  KEY_P      = 80;
  KEY_S      = 83;
  KEY_V      = 86;
  KEY_W      = 87;
  KEY_ESCAPE = 256;
  KEY_ENTER  = 257;
  KEY_TAB    = 258;
  KEY_RIGHT  = 262;
  KEY_LEFT   = 263;
  KEY_DOWN   = 264;
  KEY_UP     = 265;
  KEY_F11    = 300;

type
  TVector2 = record
    x, y: single;
  end;

  TColor = record
    r, g, b, a: byte;
  end;

  TRectangle = record
    x, y, width, height: single;
  end;

  TImage = record
    data: IntPtr;
    width, height, mipmaps, format: integer;
  end;

  TTexture2D = record
    id: longword;
    width, height, mipmaps, format: integer;
  end;

  TRenderTexture2D = record
    id: longword;
    texture: TTexture2D;
    depth: TTexture2D;
  end;

  TWave = record
    frameCount, sampleRate, sampleSize, channels: longword;
    data: IntPtr;
  end;

  TAudioStream = record
    buffer, processor: IntPtr;
    sampleRate, sampleSize, channels: longword;
  end;

  TSound = record
    stream: TAudioStream;
    frameCount: longword;
  end;

  TMusic = record
    stream: TAudioStream;
    frameCount: longword;
    looping: byte;
    ctxType: integer;
    ctxData: IntPtr;
  end;

function MakeColor(r, g, b: byte; a: byte := 255): TColor;
function MakeVec2(x, y: single): TVector2;
function MakeRect(x, y, w, h: single): TRectangle;

function ColorLightGray: TColor;
function ColorGray: TColor;
function ColorDarkGray: TColor;
function ColorGold: TColor;
function ColorOrange: TColor;
function ColorRed: TColor;
function ColorGreen: TColor;
function ColorSkyBlue: TColor;
function ColorBlack: TColor;
function ColorWhite: TColor;
function ColorRayWhite: TColor;

procedure InitWindow(width, height: integer; title: string);
procedure CloseWindow;
function WindowShouldClose: byte;
procedure SetTargetFPS(fps: integer);
procedure SetConfigFlags(flags: longword);
procedure SetWindowState(flags: longword);
procedure SetExitKey(key: integer);
procedure SetWindowIcon(image: TImage);
procedure ToggleBorderlessWindowed;
function GetFrameTime: single;
function GetScreenWidth: integer;
function GetScreenHeight: integer;
function GetRandomValue(minVal, maxVal: integer): integer;

procedure BeginDrawing;
procedure EndDrawing;
procedure ClearBackground(color: TColor);

function LoadRenderTexture(width, height: integer): TRenderTexture2D;
procedure UnloadRenderTexture(target: TRenderTexture2D);
procedure BeginTextureMode(target: TRenderTexture2D);
procedure EndTextureMode;

function LoadImageFromMemory(fileType: string; fileData: array of byte; dataSize: integer): TImage;
procedure UnloadImage(image: TImage);
function LoadTextureFromImage(image: TImage): TTexture2D;
procedure UnloadTexture(texture: TTexture2D);
procedure SetTextureFilter(texture: TTexture2D; filter: integer);

procedure DrawRectangle(posX, posY, width, height: integer; color: TColor);
procedure DrawRectangleLinesEx(rec: TRectangle; lineThick: single; color: TColor);
procedure DrawLine(startPosX, startPosY, endPosX, endPosY: integer; color: TColor);
procedure DrawCircle(centerX, centerY: integer; radius: single; color: TColor);
procedure DrawTextureRec(texture: TTexture2D; source: TRectangle; position: TVector2; tint: TColor);
procedure DrawTexturePro(texture: TTexture2D; source, dest: TRectangle; origin: TVector2; rotation: single; tint: TColor);
procedure DrawText(text: string; posX, posY, fontSize: integer; color: TColor);
function MeasureText(text: string; fontSize: integer): integer;
function Fade(color: TColor; alpha: single): TColor;

procedure InitAudioDevice;
procedure CloseAudioDevice;
procedure SetMasterVolume(volume: single);
function LoadWaveFromMemory(fileType: string; fileData: array of byte; dataSize: integer): TWave;
procedure UnloadWave(wave: TWave);
function LoadSoundFromWave(wave: TWave): TSound;
procedure UnloadSound(sound: TSound);
procedure PlaySound(sound: TSound);

function LoadMusicStreamFromMemory(fileType: string; fileData: array of byte; dataSize: integer): TMusic;
procedure UnloadMusicStream(music: TMusic);
procedure PlayMusicStream(music: TMusic);
procedure UpdateMusicStream(music: TMusic);
procedure PauseMusicStream(music: TMusic);
procedure ResumeMusicStream(music: TMusic);
procedure StopMusicStream(music: TMusic);

function IsKeyPressed(key: integer): byte;

implementation

procedure InitWindow(width, height: integer; title: string); external RAYLIB_DLL;
procedure CloseWindow; external RAYLIB_DLL;
function WindowShouldClose: byte; external RAYLIB_DLL;
procedure SetTargetFPS(fps: integer); external RAYLIB_DLL;
procedure SetConfigFlags(flags: longword); external RAYLIB_DLL;
procedure SetWindowState(flags: longword); external RAYLIB_DLL;
procedure SetExitKey(key: integer); external RAYLIB_DLL;
procedure SetWindowIcon(image: TImage); external RAYLIB_DLL;
procedure ToggleBorderlessWindowed; external RAYLIB_DLL;
function GetFrameTime: single; external RAYLIB_DLL;
function GetScreenWidth: integer; external RAYLIB_DLL;
function GetScreenHeight: integer; external RAYLIB_DLL;
function GetRandomValue(minVal, maxVal: integer): integer; external RAYLIB_DLL;

procedure BeginDrawing; external RAYLIB_DLL;
procedure EndDrawing; external RAYLIB_DLL;
procedure ClearBackground(color: TColor); external RAYLIB_DLL;

function LoadRenderTexture(width, height: integer): TRenderTexture2D; external RAYLIB_DLL;
procedure UnloadRenderTexture(target: TRenderTexture2D); external RAYLIB_DLL;
procedure BeginTextureMode(target: TRenderTexture2D); external RAYLIB_DLL;
procedure EndTextureMode; external RAYLIB_DLL;

function LoadImageFromMemory(fileType: string; fileData: array of byte; dataSize: integer): TImage; external RAYLIB_DLL;
procedure UnloadImage(image: TImage); external RAYLIB_DLL;
function LoadTextureFromImage(image: TImage): TTexture2D; external RAYLIB_DLL;
procedure UnloadTexture(texture: TTexture2D); external RAYLIB_DLL;
procedure SetTextureFilter(texture: TTexture2D; filter: integer); external RAYLIB_DLL;

procedure DrawRectangle(posX, posY, width, height: integer; color: TColor); external RAYLIB_DLL;
procedure DrawRectangleLinesEx(rec: TRectangle; lineThick: single; color: TColor); external RAYLIB_DLL;
procedure DrawLine(startPosX, startPosY, endPosX, endPosY: integer; color: TColor); external RAYLIB_DLL;
procedure DrawCircle(centerX, centerY: integer; radius: single; color: TColor); external RAYLIB_DLL;
procedure DrawTextureRec(texture: TTexture2D; source: TRectangle; position: TVector2; tint: TColor); external RAYLIB_DLL;
procedure DrawTexturePro(texture: TTexture2D; source, dest: TRectangle; origin: TVector2; rotation: single; tint: TColor); external RAYLIB_DLL;
procedure DrawText(text: string; posX, posY, fontSize: integer; color: TColor); external RAYLIB_DLL;
function MeasureText(text: string; fontSize: integer): integer; external RAYLIB_DLL;
function Fade(color: TColor; alpha: single): TColor; external RAYLIB_DLL;

procedure InitAudioDevice; external RAYLIB_DLL;
procedure CloseAudioDevice; external RAYLIB_DLL;
procedure SetMasterVolume(volume: single); external RAYLIB_DLL;
function LoadWaveFromMemory(fileType: string; fileData: array of byte; dataSize: integer): TWave; external RAYLIB_DLL;
procedure UnloadWave(wave: TWave); external RAYLIB_DLL;
function LoadSoundFromWave(wave: TWave): TSound; external RAYLIB_DLL;
procedure UnloadSound(sound: TSound); external RAYLIB_DLL;
procedure PlaySound(sound: TSound); external RAYLIB_DLL;

function LoadMusicStreamFromMemory(fileType: string; fileData: array of byte; dataSize: integer): TMusic; external RAYLIB_DLL;
procedure UnloadMusicStream(music: TMusic); external RAYLIB_DLL;
procedure PlayMusicStream(music: TMusic); external RAYLIB_DLL;
procedure UpdateMusicStream(music: TMusic); external RAYLIB_DLL;
procedure PauseMusicStream(music: TMusic); external RAYLIB_DLL;
procedure ResumeMusicStream(music: TMusic); external RAYLIB_DLL;
procedure StopMusicStream(music: TMusic); external RAYLIB_DLL;

function IsKeyPressed(key: integer): byte; external RAYLIB_DLL;

function MakeColor(r, g, b, a: byte): TColor;
begin
  Result.r := r;
  Result.g := g;
  Result.b := b;
  Result.a := a;
end;

function MakeVec2(x, y: single): TVector2;
begin
  Result.x := x;
  Result.y := y;
end;

function MakeRect(x, y, w, h: single): TRectangle;
begin
  Result.x := x;
  Result.y := y;
  Result.width := w;
  Result.height := h;
end;

function ColorLightGray: TColor := MakeColor(200, 200, 200, 255);
function ColorGray: TColor := MakeColor(130, 130, 130, 255);
function ColorDarkGray: TColor := MakeColor(80, 80, 80, 255);
function ColorGold: TColor := MakeColor(255, 203, 0, 255);
function ColorOrange: TColor := MakeColor(255, 161, 0, 255);
function ColorRed: TColor := MakeColor(230, 41, 55, 255);
function ColorGreen: TColor := MakeColor(0, 228, 48, 255);
function ColorSkyBlue: TColor := MakeColor(102, 191, 255, 255);
function ColorBlack: TColor := MakeColor(0, 0, 0, 255);
function ColorWhite: TColor := MakeColor(255, 255, 255, 255);
function ColorRayWhite: TColor := MakeColor(245, 245, 245, 255);

end.
