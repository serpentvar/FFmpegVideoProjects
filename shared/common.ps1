# Shared helpers for FFmpegVideoProjects. Keep beside the other shared scripts.
# Compatible with Windows PowerShell 5.1 and PowerShell 7.

$script:Invariant = [Globalization.CultureInfo]::InvariantCulture

function Get-FFmpegCommand {
    $cmd = Get-Command ffmpeg.exe -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command ffmpeg -ErrorAction SilentlyContinue }
    if (-not $cmd) { throw 'ffmpeg was not found in PATH. Install FFmpeg and add ffmpeg.exe to PATH.' }
    return $cmd.Source
}

function Get-FFprobeCommand {
    $cmd = Get-Command ffprobe.exe -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command ffprobe -ErrorAction SilentlyContinue }
    if (-not $cmd) { return $null }
    return $cmd.Source
}

function Get-UniqueOutputPath {
    param(
        [Parameter(Mandatory = $true)][string]$BasePath,
        [Parameter(Mandatory = $true)][string]$Extension
    )
    if (-not $Extension.StartsWith('.')) { $Extension = '.' + $Extension }
    $path = $BasePath + $Extension
    $n = 0
    while ((Test-Path -LiteralPath $path) -or (Test-Path -LiteralPath ($path + '.tmp' + $Extension))) {
        $n++
        $path = $BasePath + '_' + $n + $Extension
    }
    return $path
}

function New-TemporaryMediaPath {
    param(
        [Parameter(Mandatory = $true)][string]$Folder,
        [Parameter(Mandatory = $true)][string]$Extension
    )
    if (-not $Extension.StartsWith('.')) { $Extension = '.' + $Extension }
    return (Join-Path $Folder ([guid]::NewGuid().ToString('N') + '.tmp' + $Extension))
}

function Escape-FFmpegFilterFileName {
    param([Parameter(Mandatory = $true)][string]$FileName)
    $escaped = $FileName.Replace('\', '/')
    $escaped = $escaped.Replace(':', '\:')
    $escaped = $escaped.Replace("'", "\'")
    $escaped = $escaped.Replace('[', '\[')
    $escaped = $escaped.Replace(']', '\]')
    $escaped = $escaped.Replace(',', '\,')
    $escaped = $escaped.Replace(';', '\;')
    return $escaped
}

function Test-LoudnormEnabled {
    param([switch]$Loudnorm)
    if ($Loudnorm) { return $true }
    if ($env:FFMPEGVIDEO_LOUDNORM -eq '1') { return $true }
    return $false
}

function Get-DeliveryVideoArgs {
    param(
        [Parameter(Mandatory = $true)][ValidateSet('libx264', 'h264_nvenc')][string]$Encoder,
        [ValidateSet('standard', 'apex')][string]$Quality = 'standard'
    )
    $color = @(
        '-pix_fmt', 'yuv420p',
        '-profile:v', 'high',
        '-color_primaries', 'bt709',
        '-color_trc', 'bt709',
        '-colorspace', 'bt709'
    )
    if ($Encoder -eq 'libx264') {
        return @('-c:v', 'libx264', '-preset', 'slow', '-crf', '18') + $color
    }
    if ($Quality -eq 'apex') {
        return @('-c:v', 'h264_nvenc', '-preset', 'p5', '-rc', 'vbr', '-cq', '17', '-b:v', '12M', '-maxrate', '14M', '-bufsize', '24M') + $color
    }
    return @('-c:v', 'h264_nvenc', '-preset', 'p5', '-rc', 'vbr', '-cq', '19', '-b:v', '10M', '-maxrate', '12M', '-bufsize', '20M') + $color
}

function Get-DeliveryAudioArgs {
    return @('-c:a', 'aac', '-b:a', '192k', '-ar', '48000', '-ac', '2')
}

function Convert-HmsToSeconds {
    param([Parameter(Mandatory = $true)][string]$Text)
    if ($Text -notmatch '^(\d{1,2}):([0-5]\d):([0-5]\d)(\.\d{1,3})?$') {
        throw 'Use hh:mm:ss or hh:mm:ss.fff (minutes and seconds 00-59).'
    }
    $seconds = [double]::Parse($Matches[1], $script:Invariant) * 3600
    $seconds += [int]$Matches[2] * 60
    $seconds += [int]$Matches[3]
    if ($Matches[4]) { $seconds += [double]::Parse('0' + $Matches[4], $script:Invariant) }
    return $seconds
}

function Read-ConsoleLine {
    param([string]$Prompt)
    Write-Host $Prompt -NoNewline
    $answer = [Console]::ReadLine()
    if ($null -eq $answer) { throw 'Input closed. Cancelled.' }
    return $answer.Trim()
}

function Write-Utf8File {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$Lines
    )
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllLines($Path, $Lines, $utf8)
}

function Read-Utf8Lines {
    param([Parameter(Mandatory = $true)][string]$Path)
    $utf8 = New-Object System.Text.UTF8Encoding $false
    return [System.IO.File]::ReadAllLines($Path, $utf8)
}
