# 🐍 SnakeGame — 11 языков, 1 архитектура (raylib)

🌐 **Язык:** [English](README.md) | **Русский**

[![CI](https://github.com/jusix08062004/SnakeGame/actions/workflows/ci.yml/badge.svg)](https://github.com/jusix08062004/SnakeGame/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/jusix08062004/SnakeGame?color=22b14c)](https://github.com/jusix08062004/SnakeGame/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Docs & Pages](https://img.shields.io/badge/GitHub%20Pages-Live-brightgreen)](https://jusix08062004.github.io/SnakeGame/)

> **Автор проекта:** **JusiX** ([@jusix08062004](https://github.com/jusix08062004))

Классическая 2D-аркада «Змейка» на базе **raylib** (с использованием официальных биндингов из [raylib BINDINGS.md](https://github.com/raysan5/raylib/blob/master/BINDINGS.md)), реализованная по единой модульной архитектуре на **11 языках программирования**: **C++20**, **C# (.NET 10)**, **C3**, **Spice**, **PascalABC.NET**, **Raku++**, **Zig**, **Lua (ReiLua)**, **Go (raylib-go)**, **Rust (raylib-rs)** и **Python (raylib-python-cffi)**.

Каждая реализация также представлена в собственной автономной папке проекта (`SnakeGame-CPlusPlus`, `SnakeGame-CSharp`, `SnakeGame-C3`, `SnakeGame-Spice`, `SnakeGame-PascalABC`, `SnakeGame-RakuPP`, `SnakeGame-Zig`, `SnakeGame-Lua`, `SnakeGame-Go`, `SnakeGame-Rust`, `SnakeGame-Python`).

---

## ✨ Возможности

- **Единая модульная архитектура**: чёткое разделение на `Types` / `World` (чистая симуляция) / `Storage` / `Audio` / `Renderer` / `Game`.
- **2-слотовая очередь ввода (`InputQueue`)**: отзывчивое управление без мгновенного суицида на 180° и без потери быстрых двойных поворотов.
- **Безопасный старт и движение хвоста**: блокировка первого шага вниз в свой хвост, моментальный старт движения с места и корректное освобождение хвостовой клетки до проверки коллизий.
- **Быстрый запуск и экономия CPU**: ленивая инициализация аудио (декодирование MP3/WAV только после нажатия `[ENTER]`), предзапечённые в `RenderTexture2D` фоны меню и поля, `FLAG_VSYNC_HINT` и компактная `64×64` иконка окна.
- **Два режима игры (`[TAB]` в меню)**:
  - `WRAP` — телепортация через края поля (`highscore.txt`).
  - `WALLS` — классические смертельные стены с красной рамкой (`highscore_walls.txt`).
- **HD бесшовный спрайт-шит (`432×432`)**: тайлы `128×128` с `8px` экструзией границ, симметричным цилиндрическим затенением и отсутствием швов при любых поворотах.
- **Game Feel & Эффекты**: пульсация фруктов, золотой бонусный фрукт (`+30`) с таймером и свечением, частицы, всплывающие `+10`/`+30`, *screen shake* при столкновении, экран победы (`YOU WIN!`) при заполнении поля `20×20`.
- **Автономные ресурсы, иконки и метаданные**: все текстуры, звуки, музыка, иконка `.ico` и `VS_VERSION_INFO` (`v1.2.0`) вшиты во все 11 исполняемых файлов.

---

## 🧩 Реализации по языкам

| Язык | Папка | Связывание с raylib | Встраивание ресурсов | Выход |
|---|---|---|---|---|
| **C++20** | [`implementations/cpp`](implementations/cpp) | Статическая `raylib.lib` (MSVC v145) | Win32 `RCDATA` (`Resource.rc`) | `SnakeGame-CPP.exe` |
| **C# (.NET 10)** | [`implementations/csharp`](implementations/csharp) | [`Raylib-cs 8.0.0`](https://github.com/raylib-cs/raylib-cs) (BINDINGS.md) | `.NET EmbeddedResource` + `.ico` | `SnakeGame C#.exe` |
| **C3** | [`implementations/c3`](implementations/c3) | [`raylib55.c3l`](https://github.com/c3lang/vendor/tree/main/libraries/raylib55.c3l) (BINDINGS.md) | `$embed(...)` + `app.res` | `SnakeGame-C3.exe` |
| **Spice** | [`implementations/spice`](implementations/spice) | C-мост `raylib_bridge.c` + `raylibdll.lib` | C byte-массивы (`assets_data.c`) + `app.o` | `SnakeGame-Spice.exe` |
| **PascalABC.NET** | [`implementations/pascalabc`](implementations/pascalabc) | Прямой P/Invoke к `raylib.dll` (x64) | `{$resource ...}` + `{$mainresource}` | `SnakeGame-PascalABC.exe` |
| **Raku++** | [`implementations/rakupp`](implementations/rakupp) | `NativeCall` + `raylib_raku_bridge.dll` | Bridge DLL + GUI-лаунчер (`app.res`) | `SnakeGame-RakuPP.exe` |
| **Zig** | [`implementations/zig`](implementations/zig) | [`raylib-zig`](https://github.com/raylib-zig/raylib-zig) (BINDINGS.md) | `@embedFile(...)` (`assets.zig`) + `app.obj` | `SnakeGame-Zig.exe` |
| **Lua** | [`implementations/lua`](implementations/lua) | [`ReiLua`](https://github.com/nullstare/ReiLua) (BINDINGS.md) | Ресурсы `resources/*` + PE-ресурсы (`app.res`) | `SnakeGame-Lua.exe` |
| **Go** | [`implementations/go`](implementations/go) | [`raylib-go`](https://github.com/gen2brain/raylib-go) (BINDINGS.md) | `//go:embed` + `app_windows_amd64.syso` | `SnakeGame-Go.exe` |
| **Rust** | [`implementations/rust`](implementations/rust) | [`raylib-rs`](https://github.com/raylib-rs/raylib-rs) (BINDINGS.md) | `include_bytes!` + `winresource` | `SnakeGame-Rust.exe` |
| **Python** | [`implementations/python`](implementations/python) | [`raylib-python-cffi`](https://github.com/electronstudio/raylib-python-cffi) (BINDINGS.md) | Ресурсы `resources/*` + GUI-лаунчер (`app.res`) | `SnakeGame-Python.exe` |

---

## 🎮 Управление

| Клавиша | Действие |
|---|---|
| `W A S D` / `Стрелки` | Движение змейки (буферизуется до 2 поворотов вперёд) |
| `TAB` *(в меню)* | Переключение режима: `WRAP` / `WALLS` |
| `ENTER` / `SPACE` | Старт / Перезапуск / Снятие с паузы |
| `P` / `ESC` *(в игре)* | Пауза / Продолжить |
| `M` *(на паузе / после игры)* | Возврат в главное меню |
| `V` | Включить / выключить звук (`[MUTE]` / `[SND]`) |
| `F11` | Полноэкранный режим (Borderless Windowed) |
| `ESC` *(в меню)* | Выход из игры |

---

## 🛠️ Общая сборка

В корне проекта находятся скрипты [`build.ps1`](build.ps1) и [`build.bat`](build.bat):

```powershell
# Собрать все доступные языки (Release x64)
.\build.ps1

# Собрать конкретный язык (cpp, csharp, c3, spice, pascalabc, rakupp, zig, lua, go, rust, python)
.\build.ps1 -Target c3

# Собрать все цели и упаковать релизные архивы в dist/
.\build.ps1 -Target all -Strict -Package
```

Или двойным кликом / из `cmd`:

```bat
build.bat -Target all -Package
```

---

## 📚 Документация

- [Веб-страница проекта (GitHub Pages)](https://jusix08062004.github.io/SnakeGame/)
- [Архитектура и формат спрайт-шита](docs/ARCHITECTURE.md)
- [Руководство по каждой языковой реализации](docs/LANGUAGES.md)

---

## 📄 Лицензия

Распространяется под лицензией [MIT](LICENSE).  
© 2026 **JusiX** ([@jusix08062004](https://github.com/jusix08062004))
