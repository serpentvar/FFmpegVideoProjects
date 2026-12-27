@echo off
setlocal DisableDelayedExpansion
REM Fit the full frame in 1080x1920 with padding, libx264, 30 FPS.
REM Optional loudness normalization: set LOUDNORM=1
REM Optional first-frame preview: set PREVIEW=1
set "LOUDNORM=0"
set "PREVIEW=0"
if "%~1"=="" (
  echo Drag one or more videos onto this script.
  pause
  exit /b 1
)
set "EXTRA="
if /I "%LOUDNORM%"=="1" set "EXTRA=%EXTRA% -Loudnorm"
if /I "%PREVIEW%"=="1" set "EXTRA=%EXTRA% -Preview"
if /I "%FFMPEGVIDEO_LOUDNORM%"=="1" set "EXTRA=%EXTRA% -Loudnorm"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\shared\encode_vertical.ps1" -Layout padded -Encoder libx264 -NameSuffix shorts %EXTRA% %*
set "result=%errorlevel%"
pause
exit /b %result%
