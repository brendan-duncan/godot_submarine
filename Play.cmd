@echo off
setlocal
cd /d "%~dp0"
set "GODOT=D:\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
    echo Could not find Godot 4.8 at %GODOT%
    echo Open project.godot in Godot or update the path in Play.cmd.
    pause
    exit /b 1
)
if not exist ".godot\imported" (
    start "" /wait "%GODOT%" --path . --import
    if errorlevel 1 exit /b 1
)
start "" "%GODOT%" --path .
