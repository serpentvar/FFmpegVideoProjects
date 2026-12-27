param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$InputFiles
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\..\shared\common.ps1')

# ASS override tags stored inside SRT text. Players that ignore override tags
# will show the braces as literal text. FFmpeg's subtitles/ass filters honor them.
$styleOption = '{\fnMicrosoft JhengHei\fs24\c&HFFFFFF&\3c&H000000&}'
$timePattern = '^\d{2}:\d{2}:\d{2},\d{3} --> \d{2}:\d{2}:\d{2},\d{3}'

$success = 0
$failed = 0
try {
    if (-not $InputFiles -or $InputFiles.Count -eq 0) {
        throw 'Drag one or more SRT files onto change_srt_style.bat.'
    }
    foreach ($raw in $InputFiles) {
        try {
            if (-not (Test-Path -LiteralPath $raw)) { throw "Missing input: $raw" }
            $item = Get-Item -LiteralPath $raw
            if ($item.PSIsContainer -or $item.Length -eq 0) { throw "Not a nonempty SRT file: $raw" }
            if ($item.Extension -notmatch '^\.srt$') { throw "Expected an .srt file: $($item.FullName)" }

            $output = Get-UniqueOutputPath -BasePath (Join-Path $item.DirectoryName ($item.BaseName + '_styled')) -Extension '.srt'
            $lines = Read-Utf8Lines $item.FullName
            $modified = New-Object System.Collections.Generic.List[string]
            $expectText = $false
            foreach ($line in $lines) {
                if ($line -match $timePattern) {
                    $modified.Add($line)
                    $expectText = $true
                    continue
                }
                if ($expectText) {
                    if ($line.Trim() -eq '') {
                        $modified.Add($line)
                        $expectText = $false
                        continue
                    }
                    if ($line.StartsWith('{\')) {
                        $modified.Add($line)
                    }
                    else {
                        $modified.Add($styleOption + $line)
                    }
                    $expectText = $false
                    continue
                }
                $modified.Add($line)
            }
            Write-Utf8File -Path $output -Lines $modified.ToArray()
            $success++
            Write-Host "Subtitle style applied and saved to $output"
        }
        catch {
            $failed++
            Write-Host $_.Exception.Message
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
