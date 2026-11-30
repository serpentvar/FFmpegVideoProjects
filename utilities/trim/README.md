# Trim Utilities

## Scripts

- `mp4_trim_copy.bat`: Cut video by timestamp while copying streams.
- `mp3_trim.bat`: Cut audio by timestamp and export MP3.

When prompted, enter timestamps in `hh:mm:ss` format.

MP4 outputs use `_trim_result.mp4`. Existing outputs and temporary files are preserved; repeated cuts use `_trim_result_1.mp4`, `_trim_result_2.mp4`, and so on. Successful cuts are finalized from temporary files.
