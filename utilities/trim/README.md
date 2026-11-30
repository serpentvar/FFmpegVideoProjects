# Trim Utilities

- `mp4_trim_copy.bat`: Cut video by timestamp while copying streams.
- `trim_mp4.ps1`: Required MP4 helper; keep it beside the batch file.
- `mp3_trim.bat`: Cut audio by timestamp and export MP3 (separate workflow).

## MP4 requirements

Windows PowerShell 5.1 or later, with both `ffmpeg.exe` and `ffprobe.exe` in `PATH`.

## MP4 usage

1. Drag one or more videos onto `mp4_trim_copy.bat`.
2. Enter a start and end timestamp in `hh:mm:ss` or `hh:mm:ss.fff` format. Minutes and seconds must be between 00 and 59. Enter `n` to cancel.
3. Invalid formats, an end not later than the start, or an end beyond any valid input duration are rejected and can be re-entered. For multiple files, choose one common range within the shortest valid input; its duration is displayed.
4. Enter `y` to start, `r` to re-enter times, or `n` to cancel.

Missing, empty, unreadable, or video-free inputs are reported and counted as failures; valid inputs can continue. Outputs are written beside each input as `<input-name>_trim_result.mp4`, then `_trim_result_1.mp4`, `_trim_result_2.mp4`, and so on. Inputs and existing outputs are preserved.

FFmpeg writes to a unique temporary video first. Failed encodes are removed; if finalizing a completed video fails, the temporary video is preserved and its path is displayed. The summary reports successful and failed inputs and the console lists output locations. The launcher preserves the helper exit status and pauses so errors remain visible.

This is fast stream-copy trimming, not frame-accurate editing. Keyframe boundaries can affect the exact start and duration. All audio/video parameters remain governed by the original streams; this helper retains FFmpeg's default stream selection. See [FFmpeg stream copy and seeking](https://ffmpeg.org/ffmpeg.html).
