# Utilities

Small drag-and-drop helpers for common FFmpeg jobs that are not tied to a specific publishing target.

## Folders

- `audio`: Extract or trim audio.
- `mp4`: Re-encode MP4 files with common bitrate presets, including a true 1080p30 NVENC helper.
- `merge`: Join compatible videos in the supplied order without re-encoding.
- `remux`: Copy streams into a fresh MP4 container without re-encoding.
- `trim`: Cut audio or video by a start and end timestamp.

## Usage

Drag one or more media files onto a script. Output files are written beside the input files.

Most scripts expect `ffmpeg.exe` to be available in `PATH`. The MP4 trim, MP3 trim, merge, and MP4 re-encode helpers also require Windows PowerShell 5.1 or later. Trim helpers use `ffprobe.exe` when it is available. Some MP4 scripts use `h264_nvenc` and require an NVIDIA GPU with FFmpeg NVENC support.

The MP4 re-encode and trim helpers number outputs instead of overwriting existing files and print a success/failure summary.
