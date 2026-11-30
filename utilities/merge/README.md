# Merge Utilities

- `mp4_merge_copy.bat`: Join compatible videos without re-encoding.
- `merge_mp4.ps1`: Required helper; keep it beside the batch file.

## Requirements

Windows PowerShell 5.1 or later, with both `ffmpeg.exe` and `ffprobe.exe` in `PATH`.

## Usage

1. Select at least two videos and drag them together onto `mp4_merge_copy.bat`.
2. Review the numbered list. Windows supplies the initial order; Explorer selection click order is not guaranteed.
3. Enter `y` to start, `s` to sort by filename, `n` to cancel, or a comma-separated order such as `2,1,3`. Each current list number must appear exactly once. After changing the order, review the new list and enter `y` to start. Filename sorting is alphabetical, so use zero-padded numbers when needed.
4. The output is saved beside the first clip in the confirmed order as `<first-input-name> merge_result.mp4`. Repeated outputs use `_1`, `_2`, and so on.

Before writing output, the helper compares stream count/order, codecs, codec configuration hashes, profiles, video dimensions, pixel formats, frame rates, time bases, and audio sample rates/channel layouts. A mismatch stops the merge and identifies the differing field. These conservative checks can reject clips that would need normalization; passing them does not guarantee that every timestamp or encoded packet is valid.

Use matching clips, preferably cuts from the same recording. No automatic re-encoding or normalization is performed. See the [FFmpeg concat requirements](https://ffmpeg.org/ffmpeg-formats.html#concat).

Original inputs and existing outputs are preserved. FFmpeg writes to a unique temporary video first. Failed encodes are removed; if finalizing a completed video fails, the temporary video is preserved and its path is displayed. The final summary reports completed and failed merge jobs (one merge is one job). Cancellation creates no output. The launcher preserves the helper exit status and pauses so errors remain visible.
