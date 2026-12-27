@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" (
  echo Drag one or more SRT files onto this script.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0process_srt_style.ps1" %*
set "result=%errorlevel%"
pause
exit /b %result%
