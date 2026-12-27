@echo off
setlocal DisableDelayedExpansion
REM WIDE crop plus Apex HP overlay, NVENC.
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
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\shared\encode_vertical.ps1" -Layout apex_wide -Encoder h264_nvenc -NameSuffix mp4_reels_nv_for_APEX_Legend_health_overlay_wide %EXTRA% %*
set "result=%errorlevel%"
pause
exit /b %result%
