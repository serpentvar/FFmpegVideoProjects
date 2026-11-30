@echo off
setlocal DisableDelayedExpansion
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0merge_mp4.ps1" %*
set "result=%errorlevel%"
pause
exit /b %result%
