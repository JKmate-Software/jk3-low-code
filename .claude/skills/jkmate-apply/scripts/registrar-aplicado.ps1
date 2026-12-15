<#
  Registra un script de BD ya aplicado (skill jkmate-apply, 3.4): lo mueve de
  db-scripts/<Formulario>/pendientes/ a aplicados/<AAAAMMDD>-<nombre>.sql con el encabezado de
  trazabilidad en la primera linea, y renombra su respaldo rollback/<nombre>-rollback.sql (si existe)
  a rollback/<AAAAMMDD>-<nombre>-rollback.sql. Trabaja por bytes: el resto del archivo (encoding,
  BOM, saltos de linea) queda identico. Si la primera linea es la minima
  "-- Change: <change> | Task: <n.m>", el encabezado la reemplaza; si no, se agrega arriba.
  Correrlo solo despues de aplicado (por el agente sin errores, o confirmado por el desarrollador).

  Uso:
    powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\registrar-aplicado.ps1 -Script db-scripts\<Formulario>\pendientes\01-x.sql -Change <nombre-change> -Task 1.2 -Modo firebird-desarrollo
    ... -Modo manual [-Fecha 2026-10-23]

  Exit code: 0 ok, 2 error (script inexistente, fuera de pendientes/, destino ya existente, o la
  linea minima del script nombra otro change/task). Ante un error no mueve ni escribe nada.
#>
param(
  [Parameter(Mandatory = $true)][string]$Script,
  [Parameter(Mandatory = $true)][string]$Change,
  [Parameter(Mandatory = $true)][string]$Task,
  [Parameter(Mandatory = $true)][ValidateSet('firebird-desarrollo', 'manual')][string]$Modo,
  [string]$Fecha = (Get-Date -Format 'yyyy-MM-dd')
)

if (-not (Test-Path $Script)) { Write-Output "ERROR: no existe $Script"; exit 2 }
if ($Task -notmatch '^\d+[a-z]?(\.\d+)*$') { Write-Output "ERROR: Task '$Task' no tiene formato n.m"; exit 2 }
try { $prefijo = ([datetime]::ParseExact($Fecha, 'yyyy-MM-dd', $null)).ToString('yyyyMMdd') }
catch { Write-Output "ERROR: Fecha '$Fecha' no tiene formato AAAA-MM-DD"; exit 2 }

$origen = (Resolve-Path $Script).Path
$pendientes = Split-Path $origen -Parent
if ((Split-Path $pendientes -Leaf) -ne 'pendientes') { Write-Output "ERROR: $Script no esta en pendientes/"; exit 2 }
$dirFormulario = Split-Path $pendientes -Parent
$nombre = Split-Path $origen -Leaf

$aplicados = Join-Path $dirFormulario 'aplicados'
$destino = Join-Path $aplicados "$prefijo-$nombre"
if (Test-Path $destino) { Write-Output "ERROR: ya existe $destino"; exit 2 }
$rollback = Join-Path (Join-Path $dirFormulario 'rollback') ([IO.Path]::GetFileNameWithoutExtension($nombre) + '-rollback.sql')
$rollbackNuevo = Join-Path (Split-Path $rollback -Parent) ("$prefijo-" + (Split-Path $rollback -Leaf))
if ((Test-Path $rollback) -and (Test-Path $rollbackNuevo)) { Write-Output "ERROR: ya existe $rollbackNuevo"; exit 2 }

$bytes = [IO.File]::ReadAllBytes($origen)
$inicio = 0
if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $inicio = 3 }
$finPrimera = [Array]::IndexOf($bytes, [byte]0x0A, $inicio)
$nl = [byte[]](0x0D, 0x0A)
if ($finPrimera -ge 0) {
  $largo = $finPrimera - $inicio
  if ($finPrimera -gt $inicio -and $bytes[$finPrimera - 1] -eq 0x0D) { $largo-- } else { $nl = [byte[]](0x0A) }
  $primera = [Text.Encoding]::GetEncoding(28591).GetString($bytes, $inicio, $largo)
} else {
  $primera = [Text.Encoding]::GetEncoding(28591).GetString($bytes, $inicio, $bytes.Length - $inicio)
}

# La linea minima de jkmate-propose se reemplaza; cualquier otra primera linea se conserva
$desdeResto = $inicio
if ($primera -match '^-- Change: (\S+) \| Task: (\S+)\s*$') {
  if ($Matches[1] -ne $Change -or $Matches[2] -ne $Task) {
    Write-Output "ERROR: el script dice Change: $($Matches[1]) | Task: $($Matches[2]), no $Change | $Task"; exit 2
  }
  $desdeResto = if ($finPrimera -ge 0) { $finPrimera + 1 } else { $bytes.Length }
}

$cabecera = [Text.Encoding]::ASCII.GetBytes("-- Change: $Change | Task: $Task | Base: desarrollo | Modo: $Modo | Aplicado: $Fecha")
$salida = New-Object System.Collections.Generic.List[byte]
if ($inicio -gt 0) { $salida.AddRange([byte[]]$bytes[0..2]) }
$salida.AddRange($cabecera)
$salida.AddRange($nl)
if ($desdeResto -lt $bytes.Length) { $salida.AddRange([byte[]]$bytes[$desdeResto..($bytes.Length - 1)]) }

New-Item -ItemType Directory -Force -Path $aplicados | Out-Null
[IO.File]::WriteAllBytes($destino, $salida.ToArray())
if ((Get-Item $destino).Length -ne $salida.Count) { Write-Output "ERROR: $destino quedo incompleto; el original sigue en pendientes/"; exit 2 }
Remove-Item $origen
Write-Output "OK: $destino"

if (Test-Path $rollback) {
  Move-Item $rollback $rollbackNuevo
  Write-Output "OK: respaldo renombrado a $rollbackNuevo"
}
exit 0
