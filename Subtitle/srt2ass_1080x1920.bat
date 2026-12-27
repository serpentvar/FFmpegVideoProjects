@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" (
  echo Drag one or more SRT files onto this script.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0srt2ass.ps1" -PlayRes 1080x1920 %*
set "result=%errorlevel%"
pause
exit /b %result%
