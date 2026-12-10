param([Parameter(Mandatory)][string]$Logs)
$ErrorActionPreference = 'Stop'
$errFile = Join-Path $Logs 'play.log.err'
if (-not (Test-Path -LiteralPath $errFile -PathType Leaf)) { return }
# A normal launcher exit merges stderr into play.log and removes play.log.err.
# If the host or launcher stopped first, keep both streams before redirecting again.
$lastWrite = (Get-Item -LiteralPath $errFile).LastWriteTimeUtc
$dir = Join-Path $Logs ('interrupcion-' + $lastWrite.ToString('yyyyMMdd-HHmmss-fffffff') + 'Z')
New-Item -ItemType Directory -Path $dir -Force | Out-Null
foreach ($name in 'play.log', 'play.log.err') {
    $path = Join-Path $Logs $name
    if (Test-Path -LiteralPath $path -PathType Leaf) { Copy-Item -LiteralPath $path -Destination (Join-Path $dir $name) -Force }
}
Write-Host "Registro de la partida interrumpida: $dir"
