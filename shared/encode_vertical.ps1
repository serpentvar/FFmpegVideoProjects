# Shared 1080x1920 encoder for YouTube Shorts and Reels drag-and-drop scripts.
# Windows PowerShell 5.1 compatible.
[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$InputFiles,

    [Parameter(Mandatory = $true)]
    [ValidateSet('crop', 'crop_wide', 'filled', 'filled_wide', 'apex', 'apex_wide', 'padded')]
    [string]$Layout,

    [Parameter(Mandatory = $true)]
    [ValidateSet('libx264', 'h264_nvenc')]
    [string]$Encoder,

    [string]$NameSuffix = 'vertical',

    [switch]$BurnSubtitles,
    [switch]$Loudnorm,
    [switch]$Preview,
    [switch]$ForceUnsharp
)
# Named switches stay named so drag-and-drop file paths bind to InputFiles.

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

function Get-SarNormalize {
    return "scale=w='max(2,trunc(iw*sar/2)*2)':h=ih:flags=lanczos,setsar=1"
}

function Get-LayoutFilter {
    param(
        [string]$LayoutName,
        [bool]$AddUnsharp,
        [string]$SubtitleFilter
    )
    $sar = Get-SarNormalize
    $unsharp = ''
    if ($AddUnsharp) { $unsharp = ',unsharp=5:5:0.4:5:5:0.0' }
    $tail = $unsharp + ',setsar=1,setdar=9/16'
    if ($SubtitleFilter) { $tail = $tail + ',' + $SubtitleFilter }
    $tail = $tail + '[vout]'

    switch ($LayoutName) {
        'crop' {
            return "[0:v]$sar,scale=1080:1920:force_original_aspect_ratio=increase:force_divisible_by=2:flags=lanczos,crop=1080:1920$tail"
        }
        'crop_wide' {
            return "[0:v]$sar,scale=1512:1920:force_original_aspect_ratio=increase:force_divisible_by=2:flags=lanczos,crop=1512:1920,scale=1080:1920:flags=lanczos$tail"
        }
        'filled' {
            return "[0:v]$sar,split=2[t][b];[t]scale=1080:608:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos,pad=1080:608:(ow-iw)/2:(oh-ih)/2,setsar=1[top];[b]scale=1080:1312:force_original_aspect_ratio=increase:force_divisible_by=2:flags=lanczos,crop=1080:1312,setsar=1[bot];[top][bot]vstack=inputs=2$tail"
        }
        'filled_wide' {
            return "[0:v]$sar,split=2[t][b];[t]scale=1080:608:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos,pad=1080:608:(ow-iw)/2:(oh-ih)/2,setsar=1[top];[b]scale=1512:1312:force_original_aspect_ratio=increase:force_divisible_by=2:flags=lanczos,crop=1512:1312,scale=1080:1312:flags=lanczos,setsar=1[bot];[top][bot]vstack=inputs=2$tail"
        }
        'apex' {
            return "[0:v]$sar,split=2[m][o];[m]scale=1080:1920:force_original_aspect_ratio=increase:force_divisible_by=2:flags=lanczos,crop=1080:1920,setsar=1[main];[o]crop=w='max(2,trunc(iw*400/1920/2)*2)':h='max(2,trunc(ih*130/1080/2)*2)':x=iw*50/1920:y=ih*910/1080,scale=1080:352:flags=lanczos,setsar=1[overlay];[main][overlay]overlay=x=0:y=0$tail"
        }
        'apex_wide' {
            return "[0:v]$sar,split=2[m][o];[m]scale=1512:1920:force_original_aspect_ratio=increase:force_divisible_by=2:flags=lanczos,crop=1512:1920,scale=1080:1920:flags=lanczos,setsar=1[main];[o]crop=w='max(2,trunc(iw*400/1920/2)*2)':h='max(2,trunc(ih*130/1080/2)*2)':x=iw*50/1920:y=ih*910/1080,scale=1080:352:flags=lanczos,setsar=1[overlay];[main][overlay]overlay=x=0:y=0$tail"
        }
        'padded' {
            $padTail = ',setsar=1,fps=30,setdar=9/16'
            if ($SubtitleFilter) { $padTail = $padTail + ',' + $SubtitleFilter }
            return "[0:v]$sar,scale=1080:1920:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos,pad=1080:1920:(ow-iw)/2:(oh-ih)/2$padTail[vout]"
        }
    }
    throw "Unknown layout: $LayoutName"
}

function Find-SidecarSubtitle {
    param([Parameter(Mandatory = $true)][System.IO.FileInfo]$Video)
    $ass = Join-Path $Video.DirectoryName ($Video.BaseName + '.ass')
    $srt = Join-Path $Video.DirectoryName ($Video.BaseName + '.srt')
    if (Test-Path -LiteralPath $ass) {
        return [pscustomobject]@{ Path = $ass; Kind = 'ass'; FileName = [IO.Path]::GetFileName($ass) }
    }
    if (Test-Path -LiteralPath $srt) {
        return [pscustomobject]@{ Path = $srt; Kind = 'srt'; FileName = [IO.Path]::GetFileName($srt) }
    }
    return $null
}

function Get-SubtitleFilter {
    param($Subtitle)
    $escaped = Escape-FFmpegFilterFileName $Subtitle.FileName
    if ($Subtitle.Kind -eq 'ass') { return "ass=$escaped" }
    return "subtitles=$escaped"
}

$success = 0
$failed = 0
$ffmpeg = $null

try {
    if (-not $InputFiles -or $InputFiles.Count -eq 0) {
        throw 'Drag one or more videos onto the BAT file.'
    }
    $ffmpeg = Get-FFmpegCommand
    $useLoudnorm = Test-LoudnormEnabled -Loudnorm:$Loudnorm
    $quality = 'standard'
    if ($Layout -eq 'apex' -or $Layout -eq 'apex_wide') { $quality = 'apex' }
    $addUnsharp = $ForceUnsharp -or $Layout -eq 'filled' -or $Layout -eq 'filled_wide'

    foreach ($raw in $InputFiles) {
        $tempOutput = $null
        $encoded = $false
        $pushed = $false
        try {
            if (-not (Test-Path -LiteralPath $raw)) { throw "Missing input: $raw" }
            $item = Get-Item -LiteralPath $raw
            if ($item.PSIsContainer) { throw "Not a media file: $raw" }
            if ($item.Length -eq 0) { throw "Skipping empty input file: $($item.FullName)" }

            $subtitle = $null
            $subtitleFilter = $null
            if ($BurnSubtitles) {
                $subtitle = Find-SidecarSubtitle $item
                if (-not $subtitle) {
                    throw "Missing same-stem .ass or .srt next to: $($item.FullName)"
                }
                $subtitleFilter = Get-SubtitleFilter $subtitle
            }

            $filter = Get-LayoutFilter -LayoutName $Layout -AddUnsharp $addUnsharp -SubtitleFilter $subtitleFilter
            $suffix = $NameSuffix
            if ($Preview) { $suffix = $NameSuffix + '_preview' }

            if ($Preview) {
                $output = Get-UniqueOutputPath -BasePath (Join-Path $item.DirectoryName ($item.BaseName + '_' + $suffix)) -Extension '.png'
                $tempOutput = New-TemporaryMediaPath -Folder $item.DirectoryName -Extension '.png'
            }
            else {
                $output = Get-UniqueOutputPath -BasePath (Join-Path $item.DirectoryName ($item.BaseName + '_' + $suffix)) -Extension '.mp4'
                $tempOutput = New-TemporaryMediaPath -Folder $item.DirectoryName -Extension '.mp4'
            }

            $ffArgs = @(
                '-hide_banner', '-nostdin', '-n',
                '-i', $item.FullName,
                '-filter_complex', $filter,
                '-map', '[vout]'
            )

            if ($Preview) {
                $ffArgs += @('-frames:v', '1', '-update', '1', '-an', $tempOutput)
            }
            else {
                $ffArgs += @('-map', '0:a:0?')
                if ($useLoudnorm) {
                    $ffArgs += @('-af', 'loudnorm=I=-14:TP=-1.5:LRA=11')
                }
                $ffArgs += Get-DeliveryVideoArgs -Encoder $Encoder -Quality $quality
                $ffArgs += Get-DeliveryAudioArgs
                $ffArgs += @('-movflags', '+faststart', $tempOutput)
            }

            Write-Host "Processing: $($item.FullName)"
            if ($subtitle) { Write-Host "Burning subtitles after layout: $($subtitle.Path)" }
            if ($useLoudnorm -and -not $Preview) { Write-Host 'Loudness normalization: on (I=-14 LUFS).' }

            if ($subtitle) {
                Push-Location -LiteralPath $item.DirectoryName
                $pushed = $true
            }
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
                if ($encoded) {
                    Write-Host "Completed output preserved: $tempOutput"
                }
                else {
                    Write-Host "Partial output left for inspection: $tempOutput"
                }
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
