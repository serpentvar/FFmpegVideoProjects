# Reels Scripts

All standard and WIDE variants output 1080x1920 pixels, square pixels (SAR 1:1), and a 9:16 display aspect ratio. Source pixel aspect ratio is normalized before cropping or fitting. Video uses H.264/yuv420p and source timing; audio, when present, is converted to AAC at 192 kb/s, 48 kHz, stereo. Outputs are MP4 with faststart.

## Standard scripts

- `mp4_reels_h264_nvenc.bat`: Center crop with NVIDIA NVENC.
- `mp4_reels_libx264.bat`: Center crop with CPU encoding.
- `mp4_reels_fullscreen_overlay.bat`: Full source fitted into a padded 1080x608 top area, above a 1080x1312 center crop. Retains the mild sharpening filter.
- `mp4_reels_h264_nvenc_APEX_Legend_HP_overlay.bat`: Center crop with an Apex Legends HP overlay using NVENC.

## WIDE scripts

- `mp4_reels_h264_nvenc_wide.bat`
- `mp4_reels_libx264_wide.bat`
- `mp4_reels_fullscreen_overlay_wide.bat`
- `mp4_reels_h264_nvenc_APEX_Legend_HP_overlay_wide.bat`

WIDE uses a crop 40 percent wider than its standard counterpart and squeezes it horizontally into the same output area. Objects appear narrower. The fullscreen overlay WIDE variant changes only the lower view; the top view and HP overlay regions retain their standard layouts. For narrow source recordings, scaling to cover the wider crop may change vertical framing.

## Usage and output protection

Install FFmpeg and add `ffmpeg.exe` to `PATH`. Drag one or more videos onto a batch file. NVENC variants require a supported NVIDIA GPU and driver.

The corrected standard variants and all Reels WIDE variants write beside each input, automatically number duplicate output names, and finalize a temporary video only after FFmpeg succeeds. If finalization fails, the completed temporary video is preserved. Partial failed encodes are reported and left for inspection. The final console summary reports successful and failed files.

APEX variants scale the HP crop coordinates from a 1920x1080 source reference. They preserve the intended HUD layout only when that HUD occupies the corresponding source region.

Scripts are named after their encoders: `libx264` for CPU encoding and `h264_nvenc` for NVIDIA encoding. The local `_old` backup scripts are not included in this repository.
