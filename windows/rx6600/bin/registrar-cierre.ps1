param(
    [Parameter(Mandatory)][string]$PlayLog,
    [Parameter(Mandatory)][string]$RunFolder,
    [Parameter(Mandatory)][int]$GameId,
    [Parameter(Mandatory)][int]$ExitCode,
    [System.IO.FileInfo]$TitleReport,
    [long]$AvailableBytes = -1,
    [switch]$RamGuard
)
$ErrorActionPreference = 'Stop'
if ($ExitCode -eq 0) { return }
$context = ''
if ($TitleReport -and $TitleReport.Exists -and $TitleReport.Name -match "-$GameId\.crash\.log$") {
    $context = [IO.File]::ReadAllText($TitleReport.FullName)
}
$lines = [IO.File]::ReadAllLines($PlayLog)
$fatal = $lines -match '^larp: unhandled exception ' | Select-Object -Last 1
$paintingSite = 'larp-image-b99f876b74d4a77f\.dll\+0x3de915c \(read 0x8:'
$paintingCaller = 'larp-image-b99f876b74d4a77f\.dll\+0x3de2054\s*$'
$nullList = $false
if ($fatal -and $fatal -match "^larp: unhandled exception 0xc0000005 at $paintingSite") {
    $pos = [array]::LastIndexOf($lines, $fatal)
    $stack = $lines[$pos..([Math]::Min($pos + 10, $lines.Length - 1))]
    $nullList = [bool]($stack -match "^\s*#1\s+$paintingCaller")
}
$inHouse = $false
if ($context -match 'Camera Position:\s*<([-\d.]+),\s*([-\d.]+),\s*([-\d.]+)>') {
    $inHouse = [Math]::Abs([double]$Matches[1] + 2352) -le 10 -and
               [Math]::Abs([double]$Matches[2] + 5532) -le 10 -and
               [Math]::Abs([double]$Matches[3] - 8.5) -le 5
}
$painting = $nullList -and $inHouse -and $context -match '(?m)^\s*- \(7\) 0x5b5eeffe\b'
$reason = 'sin clasificar'
if ($RamGuard) { $reason = 'proteccion de RAM' }
elseif ($painting) { $reason = 'lectura de lista nula en el script de la casa (LARP #4214)' }
elseif ($nullList) { $reason = 'lectura de lista nula en el interprete del juego; escena por confirmar' }
elseif ($fatal) { $reason = $fatal }
elseif ($lines -match '^larp: host GPU failure:') {
    $reason = 'fallo de GPU'
    # Windows can put the DXGI reason on the next line of the localized error.
    $gpuLine = $lines -match '^larp: host GPU failure:' | Select-Object -Last 1
    $i = [array]::LastIndexOf($lines, $gpuLine)
    $gpuDetail = $lines[$i..([Math]::Min($i + 1, $lines.Length - 1))] -join ' '
    if ($gpuDetail -match '\(0x887a0007\)') { $reason = 'reinicio del dispositivo grafico (DXGI_ERROR_DEVICE_RESET)' }
    elseif ($gpuDetail -match '\(0x887a0006\)') { $reason = 'bloqueo de la GPU (DXGI_ERROR_DEVICE_HUNG)' }
}

$report = [ordered]@{ pid = $GameId; salida = $ExitCode; motivo = $reason }
if ($AvailableBytes -ge 0) { $report.ramDisponibleMiB = [math]::Round($AvailableBytes / 1MB, 1) }
if ($context -match '(?m)^Game Running Time:\s*([^\r\n]+)') { $report.tiempoDeJuego = $Matches[1] }
if ($context -match '(?m)^Frame:\s*(\d+)') { $report.cuadro = [long]$Matches[1] }
if ($context -match 'TileHeap: used \((\d+)Mb\) - total \((\d+)Mb\)') {
    $report.streamingUsadoMiB = [int]$Matches[1]
    $report.streamingTotalMiB = [int]$Matches[2]
}
if ($context -match '(?m)^Streaming Requests:\s*(\d+)') { $report.pedidosStreaming = [int]$Matches[1] }
if ($context -match '(?m)^Camera Position:\s*([^\r\n]+)') { $report.camara = $Matches[1] }
if ($painting -and -not $RamGuard) { $report.referencia = 'https://github.com/larpcity/larp/issues/4214' }
New-Item -ItemType Directory -Force -Path $RunFolder | Out-Null
$report | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $RunFolder 'cierre.json') -Encoding UTF8
Write-Host "Cierre de LARP ($GameId): $reason"
