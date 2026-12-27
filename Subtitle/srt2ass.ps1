[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$InputFiles,
    [switch]$Upper,
    [ValidateSet('1080x1920', '1920x1080')]
    [string]$PlayRes = '1080x1920'
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\common.ps1')

function Get-AssStyleLine {
    param([bool]$UpperMargin, [string]$PlayResName)
    if ($PlayResName -eq '1920x1080') {
        $fontSize = '48'
        $marginV = '40'
        if ($UpperMargin) { $marginV = '80' }
        $playX = '1920'
        $playY = '1080'
        $marginLR = '40'
    }
    else {
        # PlayRes matches the 1080x1920 Shorts/Reels canvas. MarginV 435 places
        # bottom-centered text near y=1485, below the crosshair and above platform UI.
        $fontSize = '64'
        $marginV = '435'
        if ($UpperMargin) { $marginV = '560' }
        $playX = '1080'
        $playY = '1920'
        $marginLR = '48'
    }
    $style = "Style: Default,Microsoft JhengHei,$fontSize,&H00FFFFFF,&H000000FF,&H00000000,&H80000000,-1,0,0,0,100,100,0,0,1,3,1,2,$marginLR,$marginLR,$marginV,1"
    return [pscustomobject]@{ PlayX = $playX; PlayY = $playY; Style = $style }
}

function Convert-AssDocument {
    param(
        [string[]]$Lines,
        [bool]$UpperMargin,
        [string]$PlayResName
    )
    $preset = Get-AssStyleLine -UpperMargin $UpperMargin -PlayResName $PlayResName
    $output = New-Object System.Collections.Generic.List[string]
    $inStyles = $false
    $wroteStyle = $false
    $sawPlayX = $false
    $sawPlayY = $false
    $sawScriptInfo = $false

    foreach ($line in $Lines) {
        if ($line -eq '[Script Info]') {
            $sawScriptInfo = $true
            $output.Add($line)
            continue
        }
        if ($line -match '^PlayResX:') {
            $output.Add('PlayResX: ' + $preset.PlayX)
            $sawPlayX = $true
            continue
        }
        if ($line -match '^PlayResY:') {
            $output.Add('PlayResY: ' + $preset.PlayY)
            $sawPlayY = $true
            continue
        }
        if ($line -eq '[V4+ Styles]') {
            if ($sawScriptInfo -and -not $sawPlayX) { $output.Add('PlayResX: ' + $preset.PlayX) }
            if ($sawScriptInfo -and -not $sawPlayY) { $output.Add('PlayResY: ' + $preset.PlayY) }
            $inStyles = $true
            $wroteStyle = $false
            $output.Add($line)
            continue
        }
        if ($inStyles) {
            if ($line -eq '[Events]') {
                if (-not $wroteStyle) {
                    $output.Add('Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding')
                    $output.Add($preset.Style)
                    $wroteStyle = $true
                }
                $inStyles = $false
                $output.Add('')
                $output.Add($line)
                continue
            }
            if ($line -match '^Format:') {
                $output.Add($line)
                continue
            }
            if ($line -match '^Style:') {
                if (-not $wroteStyle) {
                    $output.Add($preset.Style)
                    $wroteStyle = $true
                }
                continue
            }
            if ($line.Trim() -eq '') { continue }
            $output.Add($line)
            continue
        }
        $output.Add($line)
    }

    if (-not $sawPlayX -or -not $sawPlayY) {
        # Already inserted before styles when possible.
    }
    return , $output.ToArray()
}

$success = 0
$failed = 0
try {
    if (-not $InputFiles -or $InputFiles.Count -eq 0) {
        throw 'Drag one or more SRT files onto the BAT file.'
    }
    $ffmpeg = Get-FFmpegCommand
    foreach ($raw in $InputFiles) {
        $tempAss = $null
        try {
            if (-not (Test-Path -LiteralPath $raw)) { throw "Missing input: $raw" }
            $item = Get-Item -LiteralPath $raw
            if ($item.PSIsContainer -or $item.Length -eq 0) { throw "Not a nonempty SRT file: $raw" }
            if ($item.Extension -notmatch '^\.srt$') { throw "Expected an .srt file: $($item.FullName)" }

            $output = Get-UniqueOutputPath -BasePath (Join-Path $item.DirectoryName $item.BaseName) -Extension '.ass'
            $tempAss = New-TemporaryMediaPath -Folder $item.DirectoryName -Extension '.ass'
            Write-Host "Converting: $($item.FullName)"
            & $ffmpeg -hide_banner -nostdin -n -i $item.FullName $tempAss
            if ($LASTEXITCODE -ne 0) { throw "FFmpeg SRT to ASS conversion failed: $($item.FullName)" }

            $converted = Convert-AssDocument -Lines (Read-Utf8Lines $tempAss) -UpperMargin ([bool]$Upper) -PlayResName $PlayRes
            Write-Utf8File -Path $tempAss -Lines $converted
            [IO.File]::Move($tempAss, $output)
            $tempAss = $null
            $success++
            Write-Host "Created: $output"
        }
        catch {
            $failed++
            Write-Host $_.Exception.Message
            if ($tempAss -and (Test-Path -LiteralPath $tempAss)) {
                Remove-Item -LiteralPath $tempAss -Force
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
