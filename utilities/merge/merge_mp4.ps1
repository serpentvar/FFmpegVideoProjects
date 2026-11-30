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

$listPath = $null
$tempOutput = $null
$encoded = $false
$success = 0
$failed = 0
$cancelled = $false
try {
    if ($InputFiles.Count -lt 2) { throw 'Drag at least two videos onto the BAT file.' }
    $ffmpeg = (Get-Command ffmpeg.exe -ErrorAction Stop).Source
    $script:Probe = (Get-Command ffprobe.exe -ErrorAction Stop).Source
    $media = @($InputFiles | ForEach-Object { Get-Media $_ })
    while ($true) {
        Write-Host "`nMerge order:"
        for ($i=0; $i -lt $media.Count; $i++) { Write-Host ('{0}. {1}' -f ($i+1), $media[$i].Path) }
        $choice = Read-Choice 'y=start, s=sort by filename, n=cancel, or enter order (example 2,1,3): '
        if ($choice -ieq 'n') { $cancelled=$true; break }
        if ($choice -ieq 'y') { break }
        if ($choice -ieq 's') { $media = @($media | Sort-Object { [IO.Path]::GetFileName($_.Path) }); continue }
        $parts = @($choice -split ',')
        $indices = @()
        foreach ($part in $parts) {
            $index=0
            if (-not [int]::TryParse($part.Trim(), [ref]$index)) { $indices=@(); break }
            $indices += $index
        }
        if ($indices.Count -ne $media.Count -or @($indices | Select-Object -Unique).Count -ne $media.Count -or @($indices | Where-Object { $_ -lt 1 -or $_ -gt $media.Count }).Count -gt 0) {
            Write-Host 'Enter each displayed number exactly once.' -ForegroundColor Yellow
            continue
        }
        $media = @($indices | ForEach-Object { $media[$_-1] })
    }
    if (-not $cancelled) {
        # Conservative stream-copy checks. Matching fields do not guarantee identical codec bitstreams.
        $fields = @('codec_type','codec_name','profile','level','width','height','pix_fmt','sample_aspect_ratio','r_frame_rate','time_base','sample_rate','sample_fmt','channels','channel_layout','extradata_hash')
        $reference = $media[0]
        foreach ($clip in $media | Select-Object -Skip 1) {
            if ($clip.Streams.Count -ne $reference.Streams.Count) { throw "Incompatible stream count: $($clip.Path). No output created." }
            for ($i=0; $i -lt $reference.Streams.Count; $i++) {
                foreach ($field in $fields) {
                    $expected = [string]$reference.Streams[$i].$field
                    $actual = [string]$clip.Streams[$i].$field
                    if ($expected -cne $actual) { throw "Incompatible stream $i ($field): expected '$expected', got '$actual' in $($clip.Path). No output created." }
                }
            }
        }
        Write-Host 'Compatibility checks passed.'
        $first = Get-Item -LiteralPath $reference.Path
        $output = Get-Output (Join-Path $first.DirectoryName ($first.BaseName + ' merge_result'))
        $listPath = Join-Path $env:TEMP ('ffmpeg-merge-' + [guid]::NewGuid().ToString('N') + '.ffconcat')
        $lines = @('ffconcat version 1.0') + @($media | ForEach-Object { "file '" + $_.Path.Replace('\','/').Replace("'", "'\''") + "'" })
        [IO.File]::WriteAllLines($listPath, $lines, (New-Object Text.UTF8Encoding($false)))
        $tempOutput = New-TemporaryVideo $first.DirectoryName
        & $ffmpeg -hide_banner -nostdin -n -f concat -safe 0 -i $listPath -map 0 -c copy -movflags +faststart $tempOutput
        if ($LASTEXITCODE -ne 0) { throw 'FFmpeg merge failed. See errors above.' }
        $encoded = $true
        [IO.File]::Move($tempOutput, $output)
        $success=1
        Write-Host "Created: $output" -ForegroundColor Green
    }
}
catch { $failed=1; Write-Host $_.Exception.Message -ForegroundColor Red }
finally {
    if ($tempOutput -and [IO.File]::Exists($tempOutput)) {
        if ($encoded) { Write-Host "Completed video preserved: $tempOutput" -ForegroundColor Yellow }
        else { [IO.File]::Delete($tempOutput) }
    }
    if ($listPath -and [IO.File]::Exists($listPath)) { [IO.File]::Delete($listPath) }
    Write-Host "Summary: $success completed, $failed failed."
    if ($cancelled) { Write-Host 'Cancelled. No output created.' }
}
if ($failed) { exit 1 }
