@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" (
  echo Drag one or more audio or video files onto this script.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0trim_mp3.ps1" %*
set "result=%errorlevel%"
pause
exit /b %result%
