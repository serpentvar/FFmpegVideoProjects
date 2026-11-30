param([Parameter(ValueFromRemainingArguments=$true)][string[]]$InputFiles)
$ErrorActionPreference = 'Stop'
$script:Invariant = [Globalization.CultureInfo]::InvariantCulture
function Read-Choice([string]$Prompt) {
    Write-Host $Prompt -NoNewline
    $answer = [Console]::ReadLine()
    if ($null -eq $answer) { throw 'Input closed. Cancelled.' }
    return $answer.Trim()
}
function Get-Media([string]$Path) {
    $item = Get-Item -LiteralPath $Path
    if ($item.PSIsContainer -or $item.Length -eq 0) { throw "Not a nonempty media file: $Path" }
    $json = & $script:Probe -v error -show_streams -show_data_hash sha256 -show_format -of json $item.FullName
    if ($LASTEXITCODE -ne 0) { throw "Cannot inspect media: $Path" }
    $info = ($json -join "`n") | ConvertFrom-Json
    if (@($info.streams | Where-Object codec_type -eq 'video').Count -eq 0) { throw "No video stream: $Path" }
    $duration = 0.0
    if (-not [double]::TryParse([string]$info.format.duration, [Globalization.NumberStyles]::Float, $script:Invariant, [ref]$duration) -or $duration -le 0) { throw "Unknown duration: $Path" }
    [pscustomobject]@{ Path=$item.FullName; Duration=$duration; Streams=@($info.streams) }
}
function Get-Output([string]$Base) {
    $path = $Base + '.mp4'
    $n = 0
    while (Test-Path -LiteralPath $path) { $n++; $path = "${Base}_${n}.mp4" }
    return $path
}
function New-TemporaryVideo([string]$Folder) {
    return (Join-Path $Folder ([guid]::NewGuid().ToString('N') + '.tmp.mp4'))
}

function Convert-Time([string]$Text) {
    if ($Text -notmatch '^(\d{2,}):([0-5]\d):([0-5]\d)(\.\d{1,3})?$') { throw 'Use hh:mm:ss or hh:mm:ss.fff (minutes/seconds 00-59).' }
    $seconds = [double]::Parse($Matches[1], $script:Invariant)*3600 + [int]$Matches[2]*60 + [int]$Matches[3]
    if ($Matches[4]) { $seconds += [double]::Parse('0'+$Matches[4], $script:Invariant) }
    return $seconds
}
$success=0
$failed=0
$cancelled=$false
try {
    if ($InputFiles.Count -eq 0) { throw 'Drag one or more videos onto the BAT file.' }
    $ffmpeg = (Get-Command ffmpeg.exe -ErrorAction Stop).Source
    $script:Probe = (Get-Command ffprobe.exe -ErrorAction Stop).Source
    $media=@()
    foreach ($file in $InputFiles) {
        try { $media += Get-Media $file }
        catch { $failed++; Write-Host $_.Exception.Message -ForegroundColor Red }
    }
    if ($media.Count -gt 0) {
        $shortest = ($media | Sort-Object Duration | Select-Object -First 1)
        Write-Host ('Shortest input duration: {0:F3} seconds ({1})' -f $shortest.Duration, $shortest.Path)
        while ($true) {
            $startText = Read-Choice 'Start time (hh:mm:ss[.fff], or n=cancel): '
            if ($startText -ieq 'n') { $cancelled=$true; break }
            $endText = Read-Choice 'End time (hh:mm:ss[.fff], or n=cancel): '
            if ($endText -ieq 'n') { $cancelled=$true; break }
            try {
                $start=Convert-Time $startText
                $end=Convert-Time $endText
                if ($end -le $start) { throw 'End time must be later than start time.' }
                if ($end -gt $shortest.Duration) { throw 'End time exceeds an input duration. Choose a range within every valid input.' }
            }
            catch { Write-Host $_.Exception.Message -ForegroundColor Yellow; continue }
            $choice=Read-Choice "Trim from $startText to ${endText}? y=yes, n=cancel, r=re-enter: "
            if ($choice -ieq 'n') { $cancelled=$true; break }
            if ($choice -ieq 'y') { break }
        }
        if (-not $cancelled) {
            foreach ($clip in $media) {
                $tempOutput=$null
                $encoded=$false
                try {
                    $item=Get-Item -LiteralPath $clip.Path
                    $output=Get-Output (Join-Path $item.DirectoryName ($item.BaseName+'_trim_result'))
                    $tempOutput=New-TemporaryVideo $item.DirectoryName
                    $duration=($end-$start).ToString('0.###', $script:Invariant)
                    & $ffmpeg -hide_banner -nostdin -n -ss $startText -i $clip.Path -t $duration -c copy -avoid_negative_ts make_zero -f mp4 $tempOutput
                    if ($LASTEXITCODE -ne 0) { throw "FFmpeg trim failed: $($clip.Path)" }
                    $encoded=$true
                    [IO.File]::Move($tempOutput, $output)
                    $success++
                    Write-Host "Created: $output" -ForegroundColor Green
                }
                catch { $failed++; Write-Host $_.Exception.Message -ForegroundColor Red }
                finally {
                    if ($tempOutput -and [IO.File]::Exists($tempOutput)) {
                        if ($encoded) { Write-Host "Completed video preserved: $tempOutput" -ForegroundColor Yellow }
                        else { [IO.File]::Delete($tempOutput) }
                    }
                }
            }
        }
    }
}
catch { $failed++; Write-Host $_.Exception.Message -ForegroundColor Red }
finally {
    Write-Host "Summary: $success completed, $failed failed."
    if ($cancelled) { Write-Host 'Cancelled. No further output created.' }
}
if ($failed) { exit 1 }
