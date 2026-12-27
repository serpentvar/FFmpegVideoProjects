param([Parameter(ValueFromRemainingArguments = $true)][string[]]$InputFiles)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\..\shared\common.ps1')

function Get-AudioMedia([string]$Path) {
    $item = Get-Item -LiteralPath $Path
    if ($item.PSIsContainer -or $item.Length -eq 0) { throw "Not a nonempty media file: $Path" }
    $probe = Get-FFprobeCommand
    $duration = 0.0
    if ($probe) {
        $json = & $probe -v error -show_streams -show_format -of json $item.FullName
        if ($LASTEXITCODE -ne 0) { throw "Cannot inspect media: $Path" }
        $info = ($json -join "`n") | ConvertFrom-Json
        $hasAudio = @($info.streams | Where-Object codec_type -eq 'audio').Count -gt 0
        if (-not $hasAudio) { throw "No audio stream: $Path" }
        if (-not [double]::TryParse([string]$info.format.duration, [Globalization.NumberStyles]::Float, $script:Invariant, [ref]$duration) -or $duration -le 0) {
            throw "Unknown duration: $Path"
        }
    }
    [pscustomobject]@{ Path = $item.FullName; Duration = $duration }
}

$success = 0
$failed = 0
$cancelled = $false
try {
    if ($InputFiles.Count -eq 0) { throw 'Drag one or more audio or video files onto the BAT file.' }
    $ffmpeg = Get-FFmpegCommand
    $media = @()
    foreach ($file in $InputFiles) {
        try { $media += Get-AudioMedia $file }
        catch { $failed++; Write-Host $_.Exception.Message }
    }
    if ($media.Count -gt 0) {
        $known = @($media | Where-Object { $_.Duration -gt 0 })
        $shortest = $null
        if ($known.Count -gt 0) {
            $shortest = ($known | Sort-Object Duration | Select-Object -First 1)
            Write-Host ('Shortest known input duration: {0:F3} seconds ({1})' -f $shortest.Duration, $shortest.Path)
        }
        $start = 0.0
        $end = 0.0
        $startText = ''
        $endText = ''
        while ($true) {
            $startText = Read-ConsoleLine 'Start time (hh:mm:ss[.fff], or n=cancel): '
            if ($startText -ieq 'n') { $cancelled = $true; break }
            $endText = Read-ConsoleLine 'End time (hh:mm:ss[.fff], or n=cancel): '
            if ($endText -ieq 'n') { $cancelled = $true; break }
            try {
                $start = Convert-HmsToSeconds $startText
                $end = Convert-HmsToSeconds $endText
                if ($end -le $start) { throw 'End time must be later than start time.' }
                if ($shortest -and $end -gt $shortest.Duration) { throw 'End time exceeds an input duration. Choose a range within every valid input.' }
            }
            catch { Write-Host $_.Exception.Message; continue }
            $choice = Read-ConsoleLine "Trim from $startText to ${endText}? y=yes, n=cancel, r=re-enter: "
            if ($choice -ieq 'n') { $cancelled = $true; break }
            if ($choice -ieq 'y') { break }
        }
        if (-not $cancelled) {
            $duration = ($end - $start).ToString('0.###', $script:Invariant)
            foreach ($clip in $media) {
                $tempOutput = $null
                $encoded = $false
                try {
                    $item = Get-Item -LiteralPath $clip.Path
                    $output = Get-UniqueOutputPath -BasePath (Join-Path $item.DirectoryName ($item.BaseName + '_trim_result')) -Extension '.mp3'
                    $tempOutput = New-TemporaryMediaPath -Folder $item.DirectoryName -Extension '.mp3'
                    # -ss before -i resets timestamps, so -to would measure from the seek point.
                    # Duration (-t) is the accurate end-start length after an input seek.
                    & $ffmpeg -hide_banner -nostdin -n -ss $startText -i $clip.Path -t $duration -vn -c:a libmp3lame -b:a 128k -ar 48000 $tempOutput
                    if ($LASTEXITCODE -ne 0) { throw "FFmpeg trim failed: $($clip.Path)" }
                    $encoded = $true
                    [IO.File]::Move($tempOutput, $output)
                    $success++
                    Write-Host "Created: $output"
                }
                catch {
                    $failed++
                    Write-Host $_.Exception.Message
                    if ($tempOutput -and [IO.File]::Exists($tempOutput)) {
                        if ($encoded) { Write-Host "Completed audio preserved: $tempOutput" }
                        else { [IO.File]::Delete($tempOutput) }
                    }
                }
            }
        }
    }
}
catch { $failed++; Write-Host $_.Exception.Message }
finally {
    Write-Host "Summary: $success completed, $failed failed."
    if ($cancelled) { Write-Host 'Cancelled. No further output created.' }
}
if ($failed) { exit 1 }
