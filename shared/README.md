# Shared encoder

`encode_vertical.ps1` is the shared 1080x1920 runner used by the drag-and-drop scripts in `youtube_shorts/` and `reels/`. Keep those `.bat` files as the normal entry points. Each wrapper passes a layout, encoder, and output suffix, then forwards the dropped files.

## Layouts

- `crop`: Center-crop to 1080x1920.
- `crop_wide`: Crop 40 percent wider, then squeeze to 1080x1920.
- `filled`: Full 16:9 view fitted into a 1080x608 top panel above a 1080x1312 center crop.
- `filled_wide`: Same top panel, with a wider lower crop that is squeezed horizontally.
- `apex` / `apex_wide`: Center crop plus an Apex Legends HP overlay scaled from a 1920x1080 HUD reference.
- `padded`: Fit the entire frame inside 1080x1920 with padding and force 30 FPS.

Filled layouts apply a light unsharp mask after the 1080x1920 canvas is composed. Scaling uses `lanczos`. Outputs are H.264 High Profile, `yuv420p`, BT.709, with AAC 192 kb/s 48 kHz stereo. Only the first audio stream is mapped.

## Optional switches

Run the helper from Command Prompt or PowerShell when you need a non-default mode:

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File shared\encode_vertical.ps1 -Layout filled -Encoder libx264 -NameSuffix preview_filled -Preview clip.mp4
powershell -NoProfile -ExecutionPolicy Bypass -File shared\encode_vertical.ps1 -Layout filled -Encoder libx264 -NameSuffix filled_loudnorm -Loudnorm clip.mp4
```

- `-Preview` writes a numbered PNG of the composed first frame and skips audio.
- `-Loudnorm` applies one-pass EBU R128 normalization toward -14 LUFS. You can also set `LOUDNORM=1` at the top of a wrapper `.bat`, or set the environment variable `FFMPEGVIDEO_LOUDNORM=1`.
- `-BurnSubtitles` looks for a same-stem `.ass` file first, then `.srt`, composes the layout, and burns the subtitle onto the finished 1080x1920 canvas.

The helper writes a temporary file beside the input, then renames it to a numbered output only after FFmpeg succeeds. Existing files are never overwritten.
