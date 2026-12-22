@echo off
setlocal
python "%~dp0build\review-platforms\serve.py"
if errorlevel 1 pause
