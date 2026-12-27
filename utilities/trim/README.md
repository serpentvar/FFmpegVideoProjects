# Trim Utilities

- `mp4_trim_copy.bat`: Cut video by timestamp while copying streams.
- `trim_mp4.ps1`: Required MP4 helper; keep it beside the batch file.
- `mp3_trim.bat`: Cut audio by timestamp and export MP3.
- `trim_mp3.ps1`: Required MP3 helper; keep it beside the batch file.

## Requirements

Windows PowerShell 5.1 or later, with `ffmpeg.exe` in `PATH`. The helpers use `ffprobe.exe` when it is available to reject an end time past the shortest valid input.

## MP4 usage

1. Drag one or more videos onto `mp4_trim_copy.bat`.
2. Enter a start and end timestamp in `hh:mm:ss` or `hh:mm:ss.fff` format. Minutes and seconds must be between 00 and 59. Enter `n` to cancel.
3. Invalid formats, an end not later than the start, or an end beyond any valid input duration are rejected and can be re-entered. For multiple files, choose one common range within the shortest valid input; its duration is displayed.
4. Enter `y` to start, `r` to re-enter times, or `n` to cancel.

Missing, empty, unreadable, or video-free inputs are reported and counted as failures; valid inputs can continue. Outputs are written beside each input as `<input-name>_trim_result.mp4`, then `_trim_result_1.mp4`, `_trim_result_2.mp4`, and so on. Inputs and existing outputs are preserved.

FFmpeg writes to a unique temporary video first. Failed encodes are removed; if finalizing a completed video fails, the temporary video is preserved and its path is displayed. The summary reports successful and failed inputs and the console lists output locations. The launcher preserves the helper exit status and pauses so errors remain visible.

This is fast stream-copy trimming, not frame-accurate editing. Keyframe boundaries can affect the exact start and duration. All audio/video parameters remain governed by the original streams; this helper retains FFmpeg's default stream selection. See [FFmpeg stream copy and seeking](https://ffmpeg.org/ffmpeg.html).

## MP3 usage

1. Drag one or more audio or video files onto `mp3_trim.bat`.
2. Enter start and end timestamps in the same `hh:mm:ss` or `hh:mm:ss.fff` format used by the MP4 trimmer.
3. Confirm with `y`, re-enter with `r`, or cancel with `n`.

The helper seeks with `-ss` before `-i`, then encodes the exact `end - start` duration with `-t`. It does not use `-to` after an input seek, because that combination measures the end time from the reset timestamps and produces the wrong length. Output is 128 kb/s MP3 at 48 kHz, written as `<input-name>_trim_result.mp3` with numbered names when a file already exists.
