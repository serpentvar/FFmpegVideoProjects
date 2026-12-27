# Reels Scripts

All standard and WIDE variants output 1080x1920 pixels, square pixels (SAR 1:1), and a 9:16 display aspect ratio. Source pixel aspect ratio is normalized before cropping or fitting. Scaling uses Lanczos. Video uses H.264 High Profile / yuv420p with BT.709 tags and source timing. Audio, when present, is converted from the first audio stream to AAC at 192 kb/s, 48 kHz, stereo. Outputs are MP4 with faststart.

CPU encodes use `libx264 -preset slow -crf 18`. NVENC encodes use `-preset p5 -rc vbr -cq 19 -b:v 10M -maxrate 12M -bufsize 20M -profile:v high`. Apex overlays use `cq 17` with higher bitrate caps.

Each `.bat` file is a drag-and-drop wrapper around `shared\encode_vertical.ps1`.

## Standard scripts

- `mp4_reels_h264_nvenc.bat`: Center crop with NVIDIA NVENC.
- `mp4_reels_libx264.bat`: Center crop with CPU encoding.
- `mp4_reels_fullscreen_overlay.bat`: Full source fitted into a padded 1080x608 top area, above a 1080x1312 center crop. Retains the mild sharpening filter.
- `mp4_reels_h264_nvenc_APEX_Legend_HP_overlay.bat`: Center crop with an Apex Legends HP overlay using NVENC.
- `mp4_reels_filled_subtitles_nvenc.bat` / `mp4_reels_filled_subtitles_libx264.bat`: Compose the filled 1080x1920 layout first, then burn a same-stem `.ass` or `.srt` onto the finished canvas.
- `preview_reels_filled.bat`: Writes a numbered PNG of the composed filled layout.

## WIDE scripts

- `mp4_reels_h264_nvenc_wide.bat`
- `mp4_reels_libx264_wide.bat`
- `mp4_reels_fullscreen_overlay_wide.bat`
- `mp4_reels_h264_nvenc_APEX_Legend_HP_overlay_wide.bat`

WIDE uses a crop 40 percent wider than its standard counterpart and squeezes it horizontally into the same output area. Objects appear narrower. The fullscreen overlay WIDE variant changes only the lower view; the top view and HP overlay regions retain their standard layouts. For narrow source recordings, scaling to cover the wider crop may change vertical framing.

## Filled layout plus subtitles

Place `clip.mp4` and a same-stem `clip.ass` or `clip.srt` in the same folder, then drag the video onto a filled-subtitles script. Convert SRT with `Subtitle\srt2ass.bat` to get 1080x1920 PlayRes, Microsoft JhengHei styling, and a bottom caption position near y=1485 (`MarginV` 435).

## Usage and output protection

Install FFmpeg and add `ffmpeg.exe` to `PATH`. Drag one or more videos onto a batch file. NVENC variants require a supported NVIDIA GPU and driver.

Set `LOUDNORM=1` at the top of a wrapper, or set `FFMPEGVIDEO_LOUDNORM=1`, to enable one-pass loudness normalization toward -14 LUFS. Set `PREVIEW=1` to write a PNG preview instead of a video.

Outputs are written beside each input, automatically numbered when a name already exists, and finalized from a temporary file only after FFmpeg succeeds. If finalization fails, the completed temporary file is preserved. Partial failed encodes are reported and left for inspection. The final console summary reports successful and failed files.

APEX variants scale the HP crop coordinates from a 1920x1080 source reference. They preserve the intended HUD layout only when that HUD occupies the corresponding source region.

Scripts are named after their encoders: `libx264` for CPU encoding and `h264_nvenc` for NVIDIA encoding.
