# MP4 Utilities

Each `.bat` file is a drag-and-drop wrapper around `encode_mp4.ps1`. Timestamps come from PowerShell `Get-Date`, not `wmic`. Outputs are numbered when a name already exists, written through a temporary file, and summarized as completed or failed.

## Scripts

- `mp4_h264_nvenc_14000k.bat`: Encode with NVIDIA NVENC at 14000k. Output names include a `yyyyMMddHHmmss` timestamp.
- `mp4_h264_nvenc_1080p30_fast.bat`: Scale and pad to 1920x1080 with Lanczos, force 30 FPS, and encode with NVENC at 4500k.
- `mp4_libx264_14000k.bat`: Encode with libx264 at 14000k. Output names include a timestamp.
- `mp4_libx264_8000k.bat`: Encode with libx264 at 8000k. Output names include a timestamp.

Video is H.264 High Profile / yuv420p with BT.709 tags. Audio is converted from the first audio stream to AAC 192 kb/s, 48 kHz, stereo.
