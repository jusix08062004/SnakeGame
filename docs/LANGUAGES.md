# Реализации SnakeGame по языкам

> Автор: **JusiX** ([@jusix08062004](https://github.com/jusix08062004))

## 1. C++20 (`implementations/cpp`)
- **Компилятор**: MSVC (`v145`), `/std:c++20`, Windows x64 (`Debug` и `Release`).
- **Сборка**: `SnakeGame\SnakeGame.vcxproj`, статическая линковка с `raylib.5.5.0` (NuGet).
- **Ресурсы**: `Resource.rc` (`IDI_APP_ICON`, `VS_VERSION_INFO`, `RCDATA` для текстур/звуков).
- **Исправленные особенности**: `/NODEFAULTLIB:MSVCRT` оставлен только для `_DEBUG`, чтобы `Release` корректно линковался с CRT.

## 2. C# / .NET 10 (`implementations/csharp`)
- **Среда**: .NET 10 (`net10.0`, `WinExe`), `Raylib-cs 8.0.0`.
- **Управление ресурсами**: детерминированный `IDisposable` вместо финализаторов GC; ассеты читаются из `<EmbeddedResource>` через `Assembly.GetManifestResourceStream`.
- **Метаданные**: прописаны в `SnakeGame C#.csproj` (`Authors`, `Company`, `ApplicationIcon`, `Version`).

## 3. C3 (`implementations/c3`)
- **Компилятор**: `c3c 0.8.4+` (`windows-x64`, LLVM).
- **FFI**: прямой `extern fn` к статической `raylib.lib` (без прослойки), окно без консоли через `@winmain`.
- **Ресурсы**: встраиваются на этапе компиляции через `$embed("../resources/...")`; иконка и `VERSIONINFO` линкуются через `resources/app.res`.

## 4. Spice (`implementations/spice`)
- **Компилятор**: `spice 0.29.3+` (`windows/amd64`, LLVM + MinGW UCRT64 GCC).
- **FFI**: так как Spice использует 64-битный `double` и не имеет 32-битного `float`, добавлен тонкий C-мост `src/raylib_bridge.c` (подключается директивой `core.linker.additionalSource`) к `raylibdll.lib` + `raylib.dll`.
- **Ресурсы**: сгенерированные массивы байтов `src/assets_data.c` + `resources/app.o` (`-mwindows`).

## 5. PascalABC.NET (`implementations/pascalabc`)
- **Компилятор**: `pabcnetcclear.exe` `4.0.0.3871` (`{$platformtarget x64}`, `{$apptype windows}`).
- **FFI**: прямой P/Invoke (`external 'raylib.dll'`) с бинарно-совместимыми `record`-структурами.
- **Ресурсы**: `{$resource ...}` для графики и аудио, `{$mainresource 'resources\app.res'}` для иконки `.exe` и `VERSIONINFO`.

## 6. Raku++ (`implementations/rakupp`)
- **Среда**: `rakupp 5.13.0` (`x86_64-win32`, `libffi-8.dll`).
- **FFI**: `NativeCall` к `raylib_raku_bridge.dll` (скомпилированной MSVC `cl.exe` со статической `raylib.lib` и встроенными ассетами), т. к. Raku++ `NativeCall` не поддерживает передачу/возврат C-структур по значению.
- **Запуск**: `run.bat` или `rakupp -I lib SnakeGame.raku`.

## 7. Zig (`implementations/zig`)
- **Компилятор**: `zig 0.17.1+` (`x86_64-windows-gnu`, `-OReleaseFast`, `--subsystem windows`).
- **FFI**: прямой C ABI (`extern fn` и `extern struct` в `src/raylib.zig`) к `raylibdll.lib` + `raylib.dll` без обёрточного C-моста.
- **Ресурсы**: встраиваются на этапе компиляции через `@embedFile("resources/...")` в `assets.zig`; иконка и `VERSIONINFO` линкуются из `resources/app.obj`.
