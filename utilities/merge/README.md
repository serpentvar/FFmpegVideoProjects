# Merge Utilities

- `mp4_merge_copy.bat`: Join two or more compatible videos without re-encoding.
- `merge_mp4.ps1`: Required helper; keep it beside the batch file.

## Usage

1. Install FFmpeg and add `ffmpeg.exe` to `PATH`.
2. Select two or more videos and drag them together onto `mp4_merge_copy.bat`.
3. The console lists the merge order supplied by Windows. Explorer may place the file you grabbed first, so start dragging from the intended first clip. Selection click order is not guaranteed. To specify an exact order, run the batch file from Command Prompt with quoted file paths in the desired order.
4. The output is saved beside the first input as `<first-input-name> merge_result.mp4`. Existing outputs are preserved; new files use `_1`, `_2`, and so on.

Use clips with matching video/audio codecs, resolution, frame rate, and stream layout, such as segments cut from the same recording. This script copies all streams from the concat input and does not normalize incompatible clips. FFmpeg errors remain visible in the console.

The helper requires Windows PowerShell 5.1 or later. Inputs are preserved, and output is finalized only after FFmpeg succeeds.
