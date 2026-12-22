@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Test-SignalRun.ps1" -Suite all
if errorlevel 1 (echo FAILED) else (echo PASSED)
pause
