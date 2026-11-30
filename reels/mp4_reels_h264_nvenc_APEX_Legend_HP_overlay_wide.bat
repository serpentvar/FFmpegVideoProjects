@echo off
setlocal EnableExtensions DisableDelayedExpansion
REM WIDE: use a 40 percent wider main crop, then squeeze it horizontally.
REM Output is always 1080x1920 with square pixels and 9:16 display aspect.
REM APEX variants scale their HUD crop coordinates from a 1920x1080 reference.
set /a completed=0,failed=0
if "%~1"=="" (
  echo Drag one or more videos onto this script.
  pause
  exit /b 1
)

:next_file
if "%~1"=="" goto done
if not exist "%~f1" goto missing
set "BASE=%~dpn1_mp4_reels_nv_for_APEX_Legend_health_overlay_wide"
set "OUT=%BASE%.mp4"
set /a number=0

:check_output
set "TMP=%OUT%.tmp.mp4"
if exist "%OUT%" goto increment
if exist "%TMP%" goto increment
goto encode

:increment
set /a number+=1
set "OUT=%BASE%_%number%.mp4"
goto check_output

:encode
ffmpeg.exe -hide_banner -nostdin -n -i "%~f1" ^
  -filter_complex "[0:v]scale=w='max(2,trunc(iw*sar/2)*2)':h=ih,setsar=1,split=2[m][o];[m]scale=1512:1920:force_original_aspect_ratio=increase:force_divisible_by=2,crop=1512:1920,scale=1080:1920,setsar=1[main];[o]crop=w='max(2,trunc(iw*400/1920/2)*2)':h='max(2,trunc(ih*130/1080/2)*2)':x=iw*50/1920:y=ih*910/1080,scale=1080:352,setsar=1[overlay];[main][overlay]overlay=x=0:y=0,setsar=1,setdar=9/16[vout]" ^
  -map "[vout]" -map 0:a? -c:v h264_nvenc -preset p5 -rc vbr -cq 17 -b:v 12M -maxrate 14M -bufsize 24M -pix_fmt yuv420p -c:a aac -b:a 192k -ar 48000 -ac 2 -movflags +faststart "%TMP%"
if errorlevel 1 goto failed_encode
for %%o in ("%OUT%") do ren "%TMP%" "%%~nxo"
if errorlevel 1 goto failed_finalize
set /a completed+=1
echo Created: "%OUT%"
goto advance

:missing
echo Missing input: "%~f1"
set /a failed+=1
goto advance

:failed_encode
echo FFmpeg failed. Any partial output is at: "%TMP%"
set /a failed+=1
goto advance

:failed_finalize
echo Completed video preserved: "%TMP%"
set /a failed+=1

:advance
shift
goto next_file

:done
echo Summary: %completed% completed, %failed% failed.
pause
if %failed% GTR 0 exit /b 1
exit /b 0
