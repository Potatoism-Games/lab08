@echo off
rem Double-click to play. Set the GODOT env var if Godot is installed elsewhere.
set "G=%GODOT%"
if "%G%"=="" set "G=C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
"%G%" --headless --path "%~dp0." --import >nul 2>&1
start "" "%G%" --path "%~dp0."
