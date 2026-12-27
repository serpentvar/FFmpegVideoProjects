@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" (
  echo Drag one or more videos onto this script to mux a same-stem .srt as a soft mov_text track.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\render_subtitles.ps1" -Mode soft %*
set "result=%errorlevel%"
pause
exit /b %result%
