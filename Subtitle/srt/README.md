# SRT helpers

## Change SRT style

### `change_srt_style.bat`

1. Drag one or more SRT files onto `change_srt_style.bat`.
2. `process_srt_style.ps1` prepends ASS override tags to each caption text line.
3. The styled file is saved beside the original as `<name>_styled.srt`, or `<name>_styled_1.srt` if that name already exists.

The inserted tag is:

```text
{\fnMicrosoft JhengHei\fs24\c&HFFFFFF&\3c&H000000&}
```

These are ASS override tags stored inside SRT. FFmpeg `subtitles` / `ass` burn-in honors them. Players that ignore override tags may show the braces as literal text. If a caption already starts with `{\`, the helper leaves that line unchanged.

Keep `change_srt_style.bat` and `process_srt_style.ps1` together. PowerShell is required. UTF-8 Traditional Chinese text is preserved.

## Burn SRT into video

### `render_srt.bat` and `render_srt_h264_nvenc.bat`

1. Place `clip.mp4` and `clip.srt` in the same folder.
2. Drag the video onto the render script.
3. FFmpeg burns the SRT into the picture with the `subtitles` filter and writes `<name>_with_subtitles.mp4`.

These scripts re-encode video. They do not merely attach a soft subtitle track. Windows subtitle paths are handled by running FFmpeg from the subtitle folder and passing only the filename.

- `render_srt.bat`: libx264, CRF 18, High Profile.
- `render_srt_h264_nvenc.bat`: NVIDIA NVENC VBR, CQ 19, High Profile.

## Soft-mux SRT without re-encoding

### `add_srt.bat`

`add_srt.bat` copies the source video and first audio stream and muxes the sidecar SRT as `mov_text`. Use this when the player should be able to turn captions on or off. Output names use `_with_soft_subtitles.mp4`.

## Requirements

- FFmpeg on `PATH`
- PowerShell 5.1 or later
- NVIDIA GPU only for the NVENC burn-in script
