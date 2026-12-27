# FFmpegVideoProjects

## Introduction

This repository houses a collection of FFmpeg scripts designed to automate a variety of video editing tasks. Drag and drop video, audio, or subtitle files onto the respective Windows `.bat` scripts to crop, scale, overlay, trim, convert, or burn subtitles.

## Requirements

- FFmpeg: Install the latest version from [ffmpeg.org](https://ffmpeg.org/download.html) and make sure `ffmpeg.exe` is available in `PATH`.
- Windows PowerShell 5.1 or later. The Shorts, Reels, subtitle, trim, and MP4 utility launchers call PowerShell helpers.
- `ffprobe.exe` in `PATH` for trim helpers that validate timestamps against media duration.
- (Optional) NVIDIA GPU: Scripts with `h264_nvenc` or `nvenc` in the filename need a compatible NVIDIA GPU and FFmpeg NVENC support. Use the `libx264` variants when running without NVIDIA hardware.

## Script Folders

- `youtube`: YouTube-oriented MP4 encodes.
- `youtube_shorts`: 1080x1920 Shorts conversions, including crop, padded, filled overlay, WIDE, Apex HP overlay, preview, and filled-plus-subtitles variants.
- `reels`: Instagram Reels conversions and overlay variants, aligned with the Shorts encoder settings.
- `Subtitle`: SRT and ASS conversion, style helpers, burned-in rendering, and soft-subtitle muxing.
- `utilities`: General-purpose MP4, audio, remux, merge, and trim helpers.
- `shared`: Shared PowerShell encoder used by the Shorts and Reels `.bat` wrappers.

## Usage

Most scripts are Windows batch files intended for drag-and-drop use:

1. Install FFmpeg and make sure `ffmpeg.exe` is available in `PATH`.
2. Drag one or more media files onto the target `.bat` file.
3. Check the source file folder for the generated output.

The corrected Shorts, Reels, subtitle, trim, and MP4 utility scripts write beside each input, number duplicate output names, and finalize a temporary file only after FFmpeg succeeds. Existing outputs are preserved.

### Delivery encode defaults

Shorts and Reels delivery encodes use:

- Video: H.264 High Profile, `yuv420p`, BT.709 tags
- CPU: `libx264 -preset slow -crf 18`
- NVIDIA: `h264_nvenc -preset p5 -rc vbr -cq 19` with explicit bitrate caps (`cq 17` on Apex overlays)
- Audio: AAC 192 kb/s, 48 kHz, stereo, first audio stream only
- Scaling: `lanczos`

### Loudness normalization

Loudnorm is off by default. Enable it in any of these ways:

1. Edit a Shorts or Reels wrapper and set `LOUDNORM=1`.
2. Set the environment variable `FFMPEGVIDEO_LOUDNORM=1`.
3. Pass `-Loudnorm` to `shared\encode_vertical.ps1`.

The filter is one-pass `loudnorm=I=-14:TP=-1.5:LRA=11`.

### 📺 Tutorial Video

[![Watch the tutorial](https://img.youtube.com/vi/hmFrn8JXVTE/0.jpg)](https://www.youtube.com/shorts/hmFrn8JXVTE)

## How to Contribute

If you find any bugs or have feature requests, feel free to open an issue or submit a pull request.
