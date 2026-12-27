# YouTube Shorts Scripts

The standard variants output 1080x1920 pixels, square pixels (SAR 1:1), and a 9:16 display aspect ratio. They normalize source pixel aspect ratio before cropping or fitting, scale with Lanczos, preserve source timing except for the padded converter, encode H.264 High Profile / yuv420p with BT.709 tags, convert audio to AAC 192 kb/s 48 kHz stereo, and produce MP4 with faststart. Only the first audio stream is mapped.

CPU encodes use `libx264 -preset slow -crf 18`. NVENC encodes use `-preset p5 -rc vbr -cq 19 -b:v 10M -maxrate 12M -bufsize 20M -profile:v high`. Apex overlays use the sharper NVENC `cq 17` caps.

Each `.bat` file is a drag-and-drop wrapper around `shared\encode_vertical.ps1`.

## Scripts

- `mp4_short_h264_nvenc.bat`: Center crop with NVIDIA NVENC.
- `mp4_short_libx264.bat`: Center crop with CPU encoding.
- `mp4_short_fullscreen_overlay.bat`: Full source fitted into a 1080x608 top area with padding where necessary, above a 1080x1312 center crop. Applies the same mild sharpening as Reels filled layouts.
- `mp4_short_h264_nvenc_APEX_Legend_HP_overlay.bat`: Center crop with an Apex Legends HP overlay using NVENC.
- `mp4_short_libx264_APEX_Legend_HP_overlay.bat`: CPU variant with the same HP layout.
- `mp4_short_fullscreen_overlay_wide.bat`: WIDE filled layout. The top view is SAR-normalized and padded into 1080x608. The lower crop is up to 40 percent wider than the original, then squeezed horizontally. Objects appear narrower; a narrow source limits the available extra width.
- `mp4_short_libx264_padded.bat`: Fits the entire frame, forces 30 FPS, and converts audio to AAC.
- `mp4_short_filled_subtitles_nvenc.bat` / `mp4_short_filled_subtitles_libx264.bat`: Compose the filled 1080x1920 layout first, then burn a same-stem `.ass` or `.srt` onto the finished canvas so captions are not duplicated across the top and bottom panels.
- `preview_short_filled.bat`: Writes a numbered PNG of the composed filled layout.

## Filled layout plus subtitles

1. Convert SRT to ASS with `Subtitle\srt2ass.bat` if you want the 1080x1920 PlayRes preset (`PlayResX: 1080`, `PlayResY: 1920`, `MarginV: 435`, caption baseline near y=1485).
2. Place `clip.mp4` and `clip.ass` or `clip.srt` in the same folder.
3. Drag `clip.mp4` onto `mp4_short_filled_subtitles_nvenc.bat` or the libx264 variant.

ASS is preferred when both sidecar files exist. Subtitles are burned after the stacked canvas is built.

## Loudnorm, preview, and output protection

Set `LOUDNORM=1` at the top of a wrapper, or set `FFMPEGVIDEO_LOUDNORM=1`, to enable one-pass loudness normalization toward -14 LUFS. Set `PREVIEW=1` to write a PNG of the first composed frame instead of encoding a video.

Install FFmpeg and add `ffmpeg.exe` to `PATH`. Drag one or more videos onto a batch file. NVENC variants require a supported NVIDIA GPU and driver.

Outputs are written beside each input, automatically numbered when a name already exists, and finalized from a temporary file only after FFmpeg succeeds. If finalization fails, the completed temporary file is preserved. Partial failed encodes are reported and left for inspection. The final console summary reports successful and failed files.

APEX variants scale the HP crop coordinates from a 1920x1080 source reference. They preserve the intended HUD layout only when that HUD occupies the corresponding source region.

Scripts are named after their encoders: `libx264` for CPU encoding and `h264_nvenc` for NVIDIA encoding.

The scripts do not enforce platform duration limits. Fixed frame dimensions do not make an overlong video eligible as a Short.
