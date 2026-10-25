<#
  Parte un script de db-scripts/<Formulario>/pendientes/ en sentencias listas para enviar de a una a
  mcp__firebird-desarrollo__execute-query (skill jkmate-apply, 3.3). Es el unico tratamiento del
  texto: saca las lineas SET TERM, el terminador de cada sentencia (con un comentario "--" que le siga
  en la misma linea) y los comentarios y lineas vacias que quedan entre sentencias (cabecera del
  script). Lo que esta dentro de una sentencia sale tal cual, sin reescribir nada.

  Uso:
    powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\partir-sql.ps1 -Script db-scripts\<Formulario>\pendientes\01-x.sql
    ... -Sentencia 2

  Salida: "ENCODING: utf-8|latin-1", "SENTENCIAS: N" y cada sentencia entre "--- SENTENCIA i/N ---" y
  "--- FIN i/N ---". Con -Sentencia i, solo esa (para pasarla a execute-query sin ruido).
  Exit code: 0 ok, 2 script inexistente, vacio o con una sentencia sin terminar.
#>
param(
  [Parameter(Mandatory = $true)][string]$Script,
  [int]$Sentencia = 0
)

try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) } catch { }

if (-not (Test-Path $Script)) { Write-Output "ERROR: no existe $Script"; exit 2 }
$bytes = [IO.File]::ReadAllBytes((Resolve-Path $Script).Path)
# UTF-8 estricto; si no decodifica, es latin-1 (28591 mapea los 256 bytes sin perder nada)
try {
  $texto = (New-Object Text.UTF8Encoding($false, $true)).GetString($bytes)
  $encoding = 'utf-8'
} catch {
  $texto = [Text.Encoding]::GetEncoding(28591).GetString($bytes)
  $encoding = 'latin-1'
}
if ($texto.Length -gt 0 -and $texto[0] -eq [char]0xFEFF) { $texto = $texto.Substring(1) }
$lineas = $texto -split "`r?`n"

$terminador = ';'
$sentencias = New-Object System.Collections.Generic.List[string]
$actual = New-Object System.Collections.Generic.List[string]
$enBloque = $false   # dentro de un comentario /* ... */ de varias lineas
foreach ($l in $lineas) {
  $t = $l.Trim()
  if ($enBloque) {
    if ($actual.Count -gt 0) { $actual.Add($l) }
    if ($t.Contains('*/')) { $enBloque = $false }
    continue
  }
  if ($t -match '^SET\s+TERM\s+(.+)$') {
    if ($actual.Count -gt 0) { Write-Output "ERROR: sentencia sin terminar antes de '$t'"; exit 2 }
    # "SET TERM ^ ;", "SET TERM ^;" o "SET TERM ; ^": lo que sigue, sin el terminador vigente
    $resto = $Matches[1].Trim()
    if ($resto.EndsWith($terminador)) { $resto = $resto.Substring(0, $resto.Length - $terminador.Length) }
    $resto = $resto.Trim()
    if (-not $resto) { Write-Output "ERROR: no se entiende '$t'"; exit 2 }
    $terminador = $resto
    continue
  }
  if ($actual.Count -eq 0) {
    if ($t -eq '' -or $t.StartsWith('--')) { continue }
    if ($t.StartsWith('/*')) {
      $cierre = $t.IndexOf('*/')
      if ($cierre -lt 0) { $enBloque = $true; continue }
      if ($cierre -eq $t.Length - 2) { continue }
    }
  }
  if ($t.StartsWith('--')) { $actual.Add($l); continue }
  if ($t.StartsWith('/*') -and -not $t.Contains('*/')) { $actual.Add($l); $enBloque = $true; continue }
  if ($l.TrimEnd() -match ('^(.*)' + [regex]::Escape($terminador) + '\s*(--.*)?$')) {
    $actual.Add($Matches[1].TrimEnd())
    $sentenciaTexto = ($actual -join "`n").Trim()
    if ($sentenciaTexto) { $sentencias.Add($sentenciaTexto) }
    $actual.Clear()
  } else {
    $actual.Add($l)
  }
}
if (($actual -join '').Trim()) { Write-Output "ERROR: la ultima sentencia no termina con '$terminador'"; exit 2 }
if ($sentencias.Count -eq 0) { Write-Output "ERROR: el script no tiene sentencias"; exit 2 }

$n = $sentencias.Count
if ($Sentencia -gt 0) {
  if ($Sentencia -gt $n) { Write-Output "ERROR: el script tiene $n sentencias"; exit 2 }
  Write-Output $sentencias[$Sentencia - 1]
  exit 0
}
Write-Output "ENCODING: $encoding"
if ($encoding -eq 'latin-1') {
  Write-Output "AVISO: script en latin-1. Si tiene literales acentuados que se comparan contra datos, va manual con isql -ch ISO8859_1 (db-scripts/README.md, Rollback)."
}
Write-Output "SENTENCIAS: $n"
for ($i = 0; $i -lt $n; $i++) {
  Write-Output "--- SENTENCIA $($i + 1)/$n ---"
  Write-Output $sentencias[$i]
  Write-Output "--- FIN $($i + 1)/$n ---"
}
exit 0
