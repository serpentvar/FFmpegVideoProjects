@echo off
setlocal EnableExtensions DisableDelayedExpansion

if "%~1"=="" (
  echo Drag one or more video files onto this script.
  pause
  exit /b
)

:reinput
set "begin="
set "end="
set /p begin="Start time (hh:mm:ss, example 00:01:20): "
set /p end="End time (hh:mm:ss, example 00:02:11): "
if not defined begin goto reinput
if not defined end goto reinput
echo Trim from %begin% to %end%
set "INPUT=r"
set /p INPUT="Continue? y=yes, n=cancel, r=re-enter: "
if /I "%INPUT%"=="r" goto reinput
if /I "%INPUT%"=="n" goto done
if /I not "%INPUT%"=="y" goto reinput

:next_file
if "%~1"=="" goto done
if not exist "%~f1" goto missing_file
if %~z1 EQU 0 goto empty_file
set "BASE=%~dpn1_trim_result"
set "OUT=%BASE%.mp4"
set "TMP=%BASE%.tmp.mp4"
set /a number=0

:check_output
if exist "%OUT%" goto increment_output
if exist "%TMP%" goto increment_output
goto cut_file

:increment_output
set /a number+=1
set "OUT=%BASE%_%number%.mp4"
set "TMP=%BASE%_%number%.tmp.mp4"
goto check_output

:cut_file
ffmpeg.exe -n -ss %begin% -i "%~f1" -to %end% -c copy -avoid_negative_ts make_zero -copyts -f mp4 "%TMP%"
if errorlevel 1 goto failed
for %%o in ("%OUT%") do ren "%TMP%" "%%~nxo"
if errorlevel 1 goto rename_failed
echo Created: "%OUT%"
goto advance

:failed
echo Failed: "%~f1"
if exist "%TMP%" del /q "%TMP%"
goto advance

:rename_failed
echo Could not finalize output. Temporary video preserved: "%TMP%"
goto advance

:missing_file
echo Skipping missing input file: "%~f1"
goto advance

:empty_file
echo Skipping empty input file: "%~f1"

:advance
shift
goto next_file

:done
pause
