@echo off
setlocal
set "ENGINE=%GODOT_BIN%"
if not defined ENGINE set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot.exe.exe"
if not exist "%ENGINE%" set "ENGINE=godot"
start "Signal Run - Story" "%ENGINE%" --path "%~dp0." -- --normal-save
