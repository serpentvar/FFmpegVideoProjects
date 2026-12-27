@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" (
  echo Drag one or more videos onto this script.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0encode_mp4.ps1" -Preset libx264_14000k %*
set "result=%errorlevel%"
pause
exit /b %result%
