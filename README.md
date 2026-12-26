# 🐍 SnakeGame — 11 Languages, 1 Architecture (raylib)

🌐 **Language:** **English** | [Русский](README-RU.md)

[![CI](https://github.com/jusix08062004/SnakeGame/actions/workflows/ci.yml/badge.svg)](https://github.com/jusix08062004/SnakeGame/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/jusix08062004/SnakeGame?color=22b14c)](https://github.com/jusix08062004/SnakeGame/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Docs & Pages](https://img.shields.io/badge/GitHub%20Pages-Live-brightgreen)](https://jusix08062004.github.io/SnakeGame/)

> **Author:** **JusiX** ([@jusix08062004](https://github.com/jusix08062004))

A classic 2D Snake arcade game powered by **raylib** (using official bindings from [raylib BINDINGS.md](https://github.com/raysan5/raylib/blob/master/BINDINGS.md) wherever available), built around a unified modular architecture across **11 programming languages**: **C++20**, **C# (.NET 10)**, **C3**, **Spice**, **PascalABC.NET**, **Raku++**, **Zig**, **Lua (ReiLua)**, **Go (raylib-go)**, **Rust (raylib-rs)**, and **Python (raylib-python-cffi)**.

Each language also has its own standalone project directory alongside the monorepo (`SnakeGame-CPlusPlus`, `SnakeGame-CSharp`, `SnakeGame-C3`, `SnakeGame-Spice`, `SnakeGame-PascalABC`, `SnakeGame-RakuPP`, `SnakeGame-Zig`, `SnakeGame-Lua`, `SnakeGame-Go`, `SnakeGame-Rust`, `SnakeGame-Python`).

---

## ✨ Features

- **Unified Modular Architecture**: clean separation into `Types` / `World` (pure simulation) / `Storage` / `Audio` / `Renderer` / `Game` orchestrator.
- **2-Slot Input Queue (`InputQueue`)**: responsive steering without instant 180° self-collisions or dropped rapid double-turns.
- **Safe Spawn & Accurate Tail Collisions**: blocks downward movement into the starting tail; vacates the tail tip before checking collisions.
- **Fast Startup & Low CPU Usage**: lazy audio initialization (decodes MP3/WAV only when starting a run), pre-baked menu & checkerboard backgrounds in `RenderTexture2D`, `FLAG_VSYNC_HINT`, and compact `64×64` window icons.
- **Two Game Modes (`[TAB]` in Menu)**:
  - `WRAP` — wrap-around screen edges (`highscore.txt`).
  - `WALLS` — classic lethal borders (`highscore_walls.txt`).
- **Seamless HD Sprite Atlas (`432×432`)**: `128×128` tiles with `8px` edge extrusion and symmetric cylindrical shading—zero seams on straight segments or corners.
- **Game Feel & Polish**: pulsing apples, timed golden bonus fruit (`+30`) with glow and progress bar, particles, floating `+10`/`+30` popups, screen shake on crash, and `YOU WIN!` screen when filling the `20×20` grid.
- **Self-Contained Assets, Icons & Metadata**: embedded sprites/audio, Windows Explorer app icons (`snake.ico`), and synchronized `VS_VERSION_INFO` (`v1.2.0`) across all 11 executables.

---

## 🧩 Implementations

| Language | Directory | raylib Binding / Bridge | Asset & Resource Embedding | Output |
|---|---|---|---|---|
| **C++20** | [`implementations/cpp`](implementations/cpp) | Static `raylib.lib` (MSVC v145) | Win32 `RCDATA` (`Resource.rc`) | `SnakeGame-CPP.exe` |
| **C# (.NET 10)** | [`implementations/csharp`](implementations/csharp) | [`Raylib-cs 8.0.0`](https://github.com/raylib-cs/raylib-cs) (BINDINGS.md) | `.NET EmbeddedResource` + `.ico` | `SnakeGame C#.exe` |
| **C3** | [`implementations/c3`](implementations/c3) | [`raylib55.c3l`](https://github.com/c3lang/vendor/tree/main/libraries/raylib55.c3l) (BINDINGS.md) | `$embed(...)` + `app.res` | `SnakeGame-C3.exe` |
| **Spice** | [`implementations/spice`](implementations/spice) | Thin C bridge `raylib_bridge.c` + `raylibdll.lib` | C byte arrays (`assets_data.c`) + `app.o` | `SnakeGame-Spice.exe` |
| **PascalABC.NET** | [`implementations/pascalabc`](implementations/pascalabc) | Direct P/Invoke to `raylib.dll` (x64) | `{$resource ...}` + `{$mainresource}` | `SnakeGame-PascalABC.exe` |
| **Raku++** | [`implementations/rakupp`](implementations/rakupp) | `NativeCall` + `raylib_raku_bridge.dll` | Bridge DLL + GUI launcher (`app.res`) | `SnakeGame-RakuPP.exe` |
| **Zig** | [`implementations/zig`](implementations/zig) | [`raylib-zig`](https://github.com/raylib-zig/raylib-zig) (BINDINGS.md) | `@embedFile(...)` + `app.obj` | `SnakeGame-Zig.exe` |
| **Lua** | [`implementations/lua`](implementations/lua) | [`ReiLua`](https://github.com/nullstare/ReiLua) (BINDINGS.md) | `resources/*` + PE-stamped `app.res` | `SnakeGame-Lua.exe` |
| **Go** | [`implementations/go`](implementations/go) | [`raylib-go`](https://github.com/gen2brain/raylib-go) (BINDINGS.md) | `//go:embed` + `app_windows_amd64.syso` | `SnakeGame-Go.exe` |
| **Rust** | [`implementations/rust`](implementations/rust) | [`raylib-rs`](https://github.com/raylib-rs/raylib-rs) (BINDINGS.md) | `include_bytes!` + `winresource` | `SnakeGame-Rust.exe` |
| **Python** | [`implementations/python`](implementations/python) | [`raylib-python-cffi`](https://github.com/electronstudio/raylib-python-cffi) (BINDINGS.md) | `resources/*` + GUI launcher (`app.res`) | `SnakeGame-Python.exe` |

---

## 🎮 Controls

| Key | Action |
|---|---|
| `W A S D` / `Arrow Keys` | Move snake (2-slot direction queue) |
| `TAB` *(in Menu)* | Switch game mode: `WRAP` / `WALLS` |
| `ENTER` / `SPACE` | Start / Play Again / Resume from Pause |
| `P` / `ESC` *(in Game)* | Pause / Resume |
| `M` *(Pause / Game Over)* | Return to Main Menu |
| `V` | Toggle Mute (`[MUTE]` / `[SND]`) |
| `F11` | Toggle Borderless Fullscreen |
| `ESC` *(in Menu)* | Exit Game |

---

## 🛠️ Unified Build

Use [`build.ps1`](build.ps1) or [`build.bat`](build.bat) from the repository root:

```powershell
# Build all available languages (Release x64)
.\build.ps1

# Build a specific target (cpp, csharp, c3, spice, pascalabc, rakupp, zig, lua, go, rust, python)
.\build.ps1 -Target rust

# Build everything strictly and create release .zip packages in dist/
.\build.ps1 -Target all -Strict -Package
```

Or via `cmd`:

```bat
build.bat -Target all -Package
```

---

## 📚 Documentation

- [Project Website (GitHub Pages)](https://jusix08062004.github.io/SnakeGame/)
- [Architecture & Sprite Sheet Spec](docs/ARCHITECTURE.md)
- [Per-Language Implementation Guide](docs/LANGUAGES.md)

---

## 📄 License

Licensed under the [MIT License](LICENSE).  
© 2026 **JusiX** ([@jusix08062004](https://github.com/jusix08062004))
