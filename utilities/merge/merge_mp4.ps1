param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$InputFiles
)
$ErrorActionPreference = 'Stop'
$listPath = $null
$tempOutput = $null
try {
    if ($InputFiles.Count -lt 2) { throw 'Drag at least two videos onto the BAT file.' }
    $files = @($InputFiles | ForEach-Object {
        $item = Get-Item -LiteralPath $_
        if ($item.PSIsContainer) { throw "Not a file: $_" }
        $item.FullName
    })
    $ffmpeg = (Get-Command ffmpeg.exe -ErrorAction Stop).Source
    $first = Get-Item -LiteralPath $files[0]
    $base = Join-Path $first.DirectoryName ($first.BaseName + ' merge_result')
    $output = $base + '.mp4'
    $number = 0
    while (Test-Path -LiteralPath $output) {
        $number++
        $output = "${base}_${number}.mp4"
    }
    Write-Host 'Merge order (as supplied by Windows):'
    for ($i = 0; $i -lt $files.Count; $i++) {
        Write-Host ('{0}. {1}' -f ($i + 1), $files[$i])
    }
    $lines = @('ffconcat version 1.0') + @($files | ForEach-Object {
        "file '" + $_.Replace('\', '/').Replace("'", "'\''") + "'"
    })
    $listPath = Join-Path $env:TEMP ('ffmpeg-merge-' + [guid]::NewGuid().ToString('N') + '.ffconcat')
    [IO.File]::WriteAllLines($listPath, $lines, (New-Object Text.UTF8Encoding($false)))
    $tempOutput = Join-Path $first.DirectoryName ([guid]::NewGuid().ToString('N') + '.tmp.mp4')
    & $ffmpeg -hide_banner -n -f concat -safe 0 -i $listPath -map 0 -c copy -movflags +faststart $tempOutput
    if ($LASTEXITCODE -ne 0) { throw 'Merge failed. See FFmpeg errors above.' }
    [IO.File]::Move($tempOutput, $output)
    Write-Host "Completed: $output" -ForegroundColor Green
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
finally {
    if ($tempOutput -and [IO.File]::Exists($tempOutput)) {
        [IO.File]::Delete($tempOutput)
    }
    if ($listPath -and [IO.File]::Exists($listPath)) {
        [IO.File]::Delete($listPath)
    }
}
