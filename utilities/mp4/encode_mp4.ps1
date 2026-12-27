[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$InputFiles,

    [Parameter(Mandatory = $true)]
    [ValidateSet('nvenc_14000k', 'nvenc_1080p30_fast', 'libx264_14000k', 'libx264_8000k')]
    [string]$Preset
)
# Video paths are remaining arguments after -Preset.

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\..\shared\common.ps1')

function Get-Timestamp {
    return (Get-Date -Format 'yyyyMMddHHmmss')
}

$success = 0
$failed = 0
try {
    if (-not $InputFiles -or $InputFiles.Count -eq 0) {
        throw 'Drag one or more videos onto the BAT file.'
    }
    $ffmpeg = Get-FFmpegCommand
    $timestamp = Get-Timestamp

    foreach ($raw in $InputFiles) {
        $tempOutput = $null
        $encoded = $false
        try {
            if (-not (Test-Path -LiteralPath $raw)) { throw "Missing input: $raw" }
            $item = Get-Item -LiteralPath $raw
            if ($item.PSIsContainer -or $item.Length -eq 0) { throw "Not a nonempty video file: $raw" }

            switch ($Preset) {
                'nvenc_14000k' { $tag = $timestamp + '_14000k' }
                'libx264_14000k' { $tag = $timestamp + '_14000k' }
                'libx264_8000k' { $tag = $timestamp + '_8000k' }
                'nvenc_1080p30_fast' { $tag = '1080p30' }
            }

            $output = Get-UniqueOutputPath -BasePath (Join-Path $item.DirectoryName ($item.BaseName + '_' + $tag)) -Extension '.mp4'
            $tempOutput = New-TemporaryMediaPath -Folder $item.DirectoryName -Extension '.mp4'
            $ffArgs = @('-hide_banner', '-nostdin', '-n', '-i', $item.FullName, '-map', '0:v:0', '-map', '0:a:0?')

            switch ($Preset) {
                'nvenc_14000k' {
                    $ffArgs += @('-c:v', 'h264_nvenc', '-preset', 'p5', '-rc', 'vbr', '-b:v', '14000k', '-maxrate', '14000k', '-bufsize', '28000k', '-profile:v', 'high', '-pix_fmt', 'yuv420p')
                }
                'libx264_14000k' {
                    $ffArgs += @('-c:v', 'libx264', '-preset', 'medium', '-b:v', '14000k', '-maxrate', '14000k', '-bufsize', '28000k', '-profile:v', 'high', '-pix_fmt', 'yuv420p')
                }
                'libx264_8000k' {
                    $ffArgs += @('-c:v', 'libx264', '-preset', 'medium', '-b:v', '8000k', '-maxrate', '8000k', '-bufsize', '16000k', '-profile:v', 'high', '-pix_fmt', 'yuv420p')
                }
                'nvenc_1080p30_fast' {
                    $ffArgs += @(
                        '-vf', 'scale=1920:1080:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos,pad=1920:1080:(ow-iw)/2:(oh-ih)/2,setsar=1,fps=30',
                        '-c:v', 'h264_nvenc', '-preset', 'p5', '-rc', 'vbr', '-b:v', '4500k', '-maxrate', '4500k', '-bufsize', '9000k',
                        '-profile:v', 'high', '-pix_fmt', 'yuv420p', '-r', '30', '-g', '60'
                    )
                }
            }

            $ffArgs += @(
                '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709',
                '-c:a', 'aac', '-b:a', '192k', '-ar', '48000', '-ac', '2',
                '-movflags', '+faststart',
                $tempOutput
            )

            Write-Host "Processing: $($item.FullName)"
            & $ffmpeg @ffArgs
            if ($LASTEXITCODE -ne 0) { throw "FFmpeg failed: $($item.FullName)" }
            $encoded = $true
            [IO.File]::Move($tempOutput, $output)
            $success++
            Write-Host "Created: $output"
        }
        catch {
            $failed++
            Write-Host $_.Exception.Message
            if ($tempOutput -and (Test-Path -LiteralPath $tempOutput)) {
                if ($encoded) { Write-Host "Completed output preserved: $tempOutput" }
                else { Write-Host "Partial output left for inspection: $tempOutput" }
            }
        }
    }
}
catch {
    $failed++
    Write-Host $_.Exception.Message
}
finally {
    Write-Host "Summary: $success completed, $failed failed."
}
if ($failed -gt 0) { exit 1 }
exit 0
