@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" (
  echo Drag one or more videos onto this script. A same-stem .ass file must sit next to each video.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0render_subtitles.ps1" -Mode ass -Encoder h264_nvenc -Scale keep -Unsharp %*
set "result=%errorlevel%"
pause
exit /b %result%
