@echo off
setlocal
set "RAKU_EXE=%LOCALAPPDATA%\Programs\rakupp\bin\rakupp.exe"
if not exist "%RAKU_EXE%" set "RAKU_EXE=rakupp"
"%RAKU_EXE%" -I "%~dp0lib" "%~dp0SnakeGame.raku"
