# YouTube Shorts Scripts

The corrected standard variants output 1080x1920 pixels, square pixels (SAR 1:1), and a 9:16 display aspect ratio. They normalize source pixel aspect ratio before cropping or fitting. They preserve source timing rather than forcing 30 FPS, encode H.264/yuv420p, copy optional source audio, and produce MP4 with faststart. The source audio must be compatible with MP4.

## Scripts

- `mp4_short_h264_nvenc.bat`: Center crop with NVIDIA NVENC.
- `mp4_short_libx264.bat`: Center crop with CPU encoding; fixes the original batch conditional syntax.
- `mp4_short_fullscreen_overlay.bat`: Full source fitted into a 1080x608 top area with padding where necessary, above a 1080x1312 center crop.
- `mp4_short_h264_nvenc_APEX_Legend_HP_overlay.bat`: Center crop with an Apex Legends HP overlay using NVENC.
- `mp4_short_libx264_APEX_Legend_HP_overlay.bat`: CPU variant with the same HP layout.
- `mp4_short_fullscreen_overlay_wide.bat`: Separate WIDE layout with a 1080x608 top view and a 1080x1312 lower view. The lower crop is up to 40 percent wider than the original, then squeezed horizontally. Objects appear narrower; a narrow source limits the available extra width. This earlier WIDE variant scales the top directly to its target size rather than padding it and is intended primarily for square-pixel landscape recordings. It outputs 1080x1920 with SAR 1:1, writes directly to a uniquely numbered output, and shows completion or failure per file.
- `mp4_short_libx264_padded.bat`: Existing standalone padded converter. Fits the entire frame, forces 30 FPS, and converts audio to AAC. This older workflow retains its existing output replacement behavior.

## Usage and output protection

Install FFmpeg and add `ffmpeg.exe` to `PATH`. Drag one or more videos onto a batch file. NVENC variants require a supported NVIDIA GPU and driver.

The corrected standard variants and all Reels WIDE variants write beside each input, automatically number duplicate output names, and finalize a temporary video only after FFmpeg succeeds. If finalization fails, the completed temporary video is preserved. Partial failed encodes are reported and left for inspection. The final console summary reports successful and failed files.

APEX variants scale the HP crop coordinates from a 1920x1080 source reference. They preserve the intended HUD layout only when that HUD occupies the corresponding source region.

Scripts are named after their encoders: `libx264` for CPU encoding and `h264_nvenc` for NVIDIA encoding. The local `_old` backup scripts are not included in this repository.

The scripts do not enforce platform duration limits. Fixed frame dimensions do not make an overlong video eligible as a Short.
