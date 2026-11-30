@echo off
setlocal EnableExtensions DisableDelayedExpansion

REM Keep the full source at the top; widen the bottom view before squeezing it.
REM WIDE_PERCENT=140 means 40 percent wider than the original center crop.
set "TOPW=1080"
set "TOPH=608"
set "BOTW=1080"
set "BOTH=1312"
set "WIDE_PERCENT=140"
set /a CROPW=BOTW*WIDE_PERCENT/100
set /a CROPW=CROPW/2*2

if "%~1"=="" (
  echo Drag one or more videos onto this script.
  pause
  exit /b
)

:next_file
if "%~1"=="" goto done
set "BASE=%~dpn1_shorts_wide"
set "OUT=%BASE%.mp4"
set /a number=0

:check_output
if not exist "%OUT%" goto encode
set /a number+=1
set "OUT=%BASE%_%number%.mp4"
goto check_output

:encode
echo Wider bottom view: %WIDE_PERCENT%%% of the original crop width.
ffmpeg.exe -hide_banner -nostdin -n -i "%~f1" ^
  -filter_complex "[0:v]split=2[t][b];[t]scale=%TOPW%:%TOPH%,setsar=1[top];[b]scale=-2:%BOTH%,setsar=1,crop=w='min(iw,%CROPW%)':h=%BOTH%:x=(in_w-out_w)/2:y=0,scale=%BOTW%:%BOTH%,setsar=1[bot];[top][bot]vstack=inputs=2[vout]" ^
  -map "[vout]" -map 0:a? -c:v h264_nvenc -pix_fmt yuv420p -preset slow -cq 0 -b:v 16000k -c:a copy -movflags +faststart -shortest "%OUT%"
if errorlevel 1 (
  echo Failed. Check the FFmpeg messages above.
) else (
  echo Created: "%OUT%"
)
shift
goto next_file

:done
pause
