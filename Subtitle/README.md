# Subtitle scripts

These helpers convert, style, burn, or mux subtitles. Drag-and-drop `.bat` files call PowerShell helpers so UTF-8 Traditional Chinese text and characters such as `& | < > ^ !` are handled safely. Existing outputs are numbered instead of overwritten.

## srt2ass: Convert SRT to ASS and apply a 1080x1920 preset

1. Drag and drop one or more SRT files onto `srt2ass.bat`.
2. The helper converts only the dropped files, not every `*.srt` in the current folder.
3. The ASS file is saved beside the SRT. If `clip.ass` already exists, the new file is `clip_1.ass`, then `clip_2.ass`, and so on.

`srt2ass.bat` and `srt2ass_1080x1920.bat` write:

- `PlayResX: 1080`
- `PlayResY: 1920`
- Font: Microsoft JhengHei, size 64
- Bold: `-1`
- Alignment: bottom center
- `MarginV: 435`, which places the caption near y=1485 on a 1080x1920 canvas, below the center crosshair and above typical Shorts / Reels / TikTok bottom UI

`srt2ass_upper.bat` uses the same 1080x1920 PlayRes with `MarginV: 560` so captions sit higher.

Edit `srt2ass.ps1` if you need a different font, size, or margin. For a 1920x1080 landscape preset, run:

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File Subtitle\srt2ass.ps1 -PlayRes 1920x1080 clip.srt
```

## render_ass: Burn ASS subtitles into videos

1. Place matching ASS and video files in the same directory with the same stem.
2. Drag the video files onto a `render_ass_xxx.bat` script.
3. The helper changes into the subtitle folder and passes only the subtitle filename to FFmpeg, so Windows drive letters and backslashes do not break the `ass=` filter.

Available versions:

- `render_ass_h264.bat`: CPU encode that keeps the source resolution.
- `render_ass_h264_nvenc.bat`: NVIDIA encode that fits the frame inside 1080x1920 without stretching, then burns subtitles.
- `render_ass_h264_nvenc_no_change_res.bat`: NVIDIA encode that keeps the source resolution and applies a light unsharp mask.

Burned-in renders re-encode video and convert audio to AAC 192 kb/s 48 kHz stereo.

## SRT burn-in and soft muxing

See `srt\README.md`.

- `srt\render_srt.bat` and `srt\render_srt_h264_nvenc.bat` burn SRT text into the picture with the `subtitles` filter.
- `srt\add_srt.bat` muxes a soft `mov_text` track and copies the original video and audio streams.

## Notes

- Install FFmpeg and make sure `ffmpeg.exe` is on `PATH`.
- PowerShell 5.1 or later is required.
- NVENC scripts need a supported NVIDIA GPU.
