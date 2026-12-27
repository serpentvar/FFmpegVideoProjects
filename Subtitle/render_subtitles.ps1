[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$InputFiles,

    [Parameter(Mandatory = $true)]
    [ValidateSet('ass', 'srt', 'soft')]
    [string]$Mode,

    [ValidateSet('libx264', 'h264_nvenc')]
    [string]$Encoder = 'libx264',

    [ValidateSet('keep', '1080x1920')]
    [string]$Scale = 'keep',

    [switch]$Unsharp
)
# File paths are remaining arguments after the named mode switches.

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\common.ps1')

function Find-Sidecar {
    param($Video, [string]$Extension)
    $path = Join-Path $Video.DirectoryName ($Video.BaseName + $Extension)
    if (Test-Path -LiteralPath $path) { return Get-Item -LiteralPath $path }
    return $null
}

$success = 0
$failed = 0
try {
    if (-not $InputFiles -or $InputFiles.Count -eq 0) {
        throw 'Drag one or more videos onto the BAT file.'
    }
    $ffmpeg = Get-FFmpegCommand

    foreach ($raw in $InputFiles) {
        $tempOutput = $null
        $encoded = $false
        $pushed = $false
        try {
            if (-not (Test-Path -LiteralPath $raw)) { throw "Missing input: $raw" }
            $item = Get-Item -LiteralPath $raw
            if ($item.PSIsContainer -or $item.Length -eq 0) { throw "Not a nonempty video file: $raw" }

            $suffix = '_with_subtitles'
            if ($Mode -eq 'soft') { $suffix = '_with_soft_subtitles' }
            $output = Get-UniqueOutputPath -BasePath (Join-Path $item.DirectoryName ($item.BaseName + $suffix)) -Extension '.mp4'
            $tempOutput = New-TemporaryMediaPath -Folder $item.DirectoryName -Extension '.mp4'

            $ffArgs = @('-hide_banner', '-nostdin', '-n', '-i', $item.FullName)

            if ($Mode -eq 'soft') {
                $srt = Find-Sidecar $item '.srt'
                if (-not $srt) { throw "Missing subtitle file: $($item.BaseName).srt" }
                $ffArgs += @(
                    '-i', $srt.FullName,
                    '-map', '0:v:0', '-map', '0:a:0?', '-map', '1:0',
                    '-c:v', 'copy', '-c:a', 'copy', '-c:s', 'mov_text',
                    '-movflags', '+faststart',
                    $tempOutput
                )
            }
            else {
                $ext = '.ass'
                if ($Mode -eq 'srt') { $ext = '.srt' }
                $sub = Find-Sidecar $item $ext
                if (-not $sub) { throw "Missing subtitle file: $($item.BaseName)$ext" }

                $escaped = Escape-FFmpegFilterFileName $sub.Name
                $subFilter = "ass=$escaped"
                if ($Mode -eq 'srt') { $subFilter = "subtitles=$escaped" }

                $filters = New-Object System.Collections.Generic.List[string]
                if ($Scale -eq '1080x1920') {
                    $filters.Add("scale=w='max(2,trunc(iw*sar/2)*2)':h=ih:flags=lanczos")
                    $filters.Add('setsar=1')
                    $filters.Add('scale=1080:1920:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos')
                    $filters.Add('pad=1080:1920:(ow-iw)/2:(oh-ih)/2')
                    $filters.Add('setsar=1')
                }
                # Burn after any resize so a 1080x1920 ASS PlayRes matches the final canvas.
                $filters.Add($subFilter)
                if ($Unsharp) { $filters.Add('unsharp=5:5:1.0:5:5:0.0') }

                $ffArgs += @(
                    '-map', '0:v:0', '-map', '0:a:0?',
                    '-vf', ($filters -join ','),
                    '-c:v', $Encoder
                )
                if ($Encoder -eq 'libx264') {
                    $ffArgs += @('-preset', 'slow', '-crf', '18', '-profile:v', 'high', '-pix_fmt', 'yuv420p')
                }
                else {
                    $ffArgs += @('-preset', 'p5', '-rc', 'vbr', '-cq', '19', '-b:v', '10M', '-maxrate', '12M', '-bufsize', '20M', '-profile:v', 'high', '-pix_fmt', 'yuv420p')
                }
                $ffArgs += @(
                    '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709',
                    '-c:a', 'aac', '-b:a', '192k', '-ar', '48000', '-ac', '2',
                    '-movflags', '+faststart',
                    $tempOutput
                )

                Push-Location -LiteralPath $item.DirectoryName
                $pushed = $true
            }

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
        finally {
            if ($pushed) { Pop-Location }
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
