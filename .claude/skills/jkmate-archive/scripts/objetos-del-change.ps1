<#
  Lista los objetos de BD que crearon o modificaron los scripts ya aplicados de un change (skill
  jkmate-archive, paso Migracion; design D3 de ap-migraciones-al-archivar-change). Sirve para buscar
  en DB_AUDITORIA_CAMBIOS las filas pendientes y sin change que se pueden adoptar.

  Recorre db-scripts/*/aplicados/*.sql (incluidos los revertir-*) y se queda con los que tienen en la
  primera linea el encabezado "-- Change: <nombre>" (seguido de " |" o fin de linea). Parte cada uno
  con jkmate-apply/scripts/partir-sql.ps1 (misma logica que al aplicarlo) y, por cada sentencia DDL,
  devuelve el tipo de objeto con los valores de DDL_AUDITAR_DB (PROCEDURE, TABLE, TRIGGER, VIEW,
  EXCEPTION, SEQUENCE, INDEX, DOMAIN, FUNCTION, PACKAGE, PACKAGE BODY) y el nombre (en mayuscula salvo
  entre comillas).

  Uso:
    powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-archive\scripts\objetos-del-change.ps1 -Change <nombre-change>

  Con -Archivos (lista separada por coma de rutas relativas a la raiz o absolutas) no busca en
  aplicados/: parte exactamente esos archivos (p. ej. los de pendientes/ que referencia tasks.md;
  _shared/migraciones-pendientes.md, filtros --tabla/--sp). -Change es opcional en ese caso. La
  salida tiene la misma forma; "fecha" sale null salvo que el nombre empiece con AAAAMMDD-.
    ... objetos-del-change.ps1 -Archivos db-scripts/LibroBanco/pendientes/x.sql,db-scripts/Y/pendientes/z.sql

  Salida (JSON por stdout):
    { "change", "fecha_desde" (la menor de los archivos, AAAA-MM-DD o null),
      "archivos": [ruta, ...],
      "objetos": [ { "tipo_objeto", "nombre_objeto", "archivo", "fecha" } ],   (sin repetir tipo+nombre+archivo)
      "sin_objeto": [ { "archivo", "sentencia", "inicio" } ],                     (DML, GRANT, COMMENT... no auditados)
      "errores": [ { "archivo", "error" } ] }                                     (partir-sql.ps1 con exit 2)
  Exit code: 0 ok (aunque no haya archivos del change), 2 uso invalido o raiz del repo no encontrada.
#>
param(
  [string]$Change,
  [string[]]$Archivos
)

try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) } catch { }
trap { Write-Output "ERROR: $_"; exit 2 }

# -Archivos llega como un solo string con comas cuando se invoca con -File
$listaArchivos = @()
if ($Archivos) { $listaArchivos = @($Archivos | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
if ($listaArchivos.Count -eq 0 -and -not $Change) { Write-Output "ERROR: falta -Change o -Archivos"; exit 2 }
if ($Change -and $Change -notmatch '^[a-z0-9]+(?:-[a-z0-9]+)*$') { Write-Output "ERROR: nombre de change invalido '$Change'"; exit 2 }

# Raiz del repo: tres niveles arriba de .claude\skills\jkmate-archive\scripts
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
$partir = Join-Path $raiz '.claude\skills\jkmate-apply\scripts\partir-sql.ps1'
$dbScripts = Join-Path $raiz 'db-scripts'
if (-not (Test-Path $partir) -or -not (Test-Path $dbScripts)) { Write-Output "ERROR: no se encontro partir-sql.ps1 o db-scripts/ bajo $raiz"; exit 2 }

$patronEncabezado = '^\s*--\s*Change:\s*' + [regex]::Escape($Change) + '\s*(\||$)'

function Get-PrimeraLinea([string]$ruta) {
  $bytes = [IO.File]::ReadAllBytes($ruta)
  $n = [Math]::Min($bytes.Length, 4096)
  $texto = [Text.Encoding]::GetEncoding(28591).GetString($bytes, 0, $n)
  if ($texto.StartsWith([string][char]0xEF + [char]0xBB + [char]0xBF)) { $texto = $texto.Substring(3) }
  return ($texto -split "`r?`n")[0]
}

function Get-Nombre([string]$crudo) {
  if ($crudo.StartsWith('"')) { return $crudo.Trim('"') }
  return $crudo.ToUpperInvariant()
}

# Sin comentarios iniciales (lineas -- y bloques /* */) para reconocer el verbo de la sentencia
function Get-Cuerpo([string]$s) {
  $t = $s.TrimStart()
  while ($true) {
    if ($t.StartsWith('--')) { $i = $t.IndexOf("`n"); if ($i -lt 0) { return '' }; $t = $t.Substring($i + 1).TrimStart(); continue }
    if ($t.StartsWith('/*')) { $i = $t.IndexOf('*/'); if ($i -lt 0) { return '' }; $t = $t.Substring($i + 2).TrimStart(); continue }
    return $t
  }
}

$id = '("[^"]+"|[A-Za-z][A-Za-z0-9_$]*)'
$verbo = '(?:CREATE\s+OR\s+ALTER|RECREATE|CREATE|ALTER|DROP)'
$reglas = @(
  @{ re = "^$verbo\s+(?:UNIQUE\s+)?(?:ASC(?:ENDING)?\s+|DESC(?:ENDING)?\s+)?INDEX\s+$id"; tipo = 'INDEX' },
  @{ re = "^$verbo\s+GLOBAL\s+TEMPORARY\s+TABLE\s+$id"; tipo = 'TABLE' },
  # DDL_AUDITAR_DB no audita ALTER SEQUENCE/GENERATOR (ni SET GENERATOR): quedan en sin_objeto
  @{ re = "^(?:CREATE\s+OR\s+ALTER|RECREATE|CREATE|DROP)\s+(?:SEQUENCE|GENERATOR)\s+$id"; tipo = 'SEQUENCE' },
  @{ re = "^$verbo\s+PACKAGE\s+BODY\s+$id"; tipo = 'PACKAGE BODY' },
  @{ re = "^$verbo\s+(PROCEDURE|TABLE|TRIGGER|VIEW|EXCEPTION|DOMAIN|FUNCTION|PACKAGE)\s+$id"; tipo = $null }
)

if ($listaArchivos.Count -gt 0) {
  $sqls = @(foreach ($a in $listaArchivos) {
    $ruta = if ([IO.Path]::IsPathRooted($a)) { $a } else { Join-Path $raiz $a }
    if (-not (Test-Path $ruta -PathType Leaf)) { Write-Output "ERROR: no existe el archivo '$a'"; exit 2 }
    Get-Item $ruta
  })
} else {
  $sqls = @(Get-ChildItem -Path $dbScripts -Filter '*.sql' -Recurse -File |
    Where-Object { $_.Directory.Name -eq 'aplicados' -and $_.Directory.Parent.Parent.FullName -eq (Get-Item $dbScripts).FullName } |
    Where-Object { (Get-PrimeraLinea $_.FullName) -match $patronEncabezado } |
    Sort-Object Name)
}

$objetos = New-Object System.Collections.Generic.List[object]
$sinObjeto = New-Object System.Collections.Generic.List[object]
$errores = New-Object System.Collections.Generic.List[object]
$vistos = @{}
$fechas = New-Object System.Collections.Generic.List[string]
$rutas = New-Object System.Collections.Generic.List[string]

foreach ($f in $sqls) {
  $rel = $f.FullName.Substring($raiz.Length).TrimStart('\') -replace '\\', '/'
  $rutas.Add($rel)
  $fecha = $null
  if ($f.Name -match '^(\d{4})(\d{2})(\d{2})-') { $fecha = "$($Matches[1])-$($Matches[2])-$($Matches[3])"; $fechas.Add($fecha) }

  $salida = & powershell -NoProfile -ExecutionPolicy Bypass -File $partir -Script $f.FullName
  if ($LASTEXITCODE -ne 0) { $errores.Add([ordered]@{ archivo = $rel; error = ($salida -join ' ') }); continue }

  $sentencias = New-Object System.Collections.Generic.List[string]
  $actual = $null
  foreach ($l in $salida) {
    if ($l -match '^--- SENTENCIA \d+/\d+ ---$') { $actual = New-Object System.Collections.Generic.List[string]; continue }
    if ($l -match '^--- FIN \d+/\d+ ---$') { $sentencias.Add(($actual -join "`n")); $actual = $null; continue }
    if ($null -ne $actual) { $actual.Add($l) }
  }

  for ($i = 0; $i -lt $sentencias.Count; $i++) {
    $cuerpo = Get-Cuerpo $sentencias[$i]
    $plano = ($cuerpo -replace '\s+', ' ').Trim()
    $tipo = $null; $nombre = $null
    foreach ($r in $reglas) {
      $m = [regex]::Match($plano, $r.re, 'IgnoreCase')
      if ($m.Success) {
        if ($r.tipo) { $tipo = $r.tipo; $nombre = Get-Nombre $m.Groups[1].Value }
        else { $tipo = $m.Groups[1].Value.ToUpperInvariant(); $nombre = Get-Nombre $m.Groups[2].Value }
        break
      }
    }
    if (-not $tipo) {
      $inicio = if ($plano.Length -gt 60) { $plano.Substring(0, 60) } else { $plano }
      $sinObjeto.Add([ordered]@{ archivo = $rel; sentencia = $i + 1; inicio = $inicio })
      continue
    }
    $clave = "$tipo|$nombre|$rel"
    if ($vistos.ContainsKey($clave)) { continue }
    $vistos[$clave] = $true
    $objetos.Add([ordered]@{ tipo_objeto = $tipo; nombre_objeto = $nombre; archivo = $rel; fecha = $fecha })
  }
}

$fechaDesde = $null
if ($fechas.Count -gt 0) { $fechaDesde = ($fechas | Sort-Object | Select-Object -First 1) }

$resultado = [ordered]@{
  change      = $Change
  fecha_desde = $fechaDesde
  archivos    = $rutas.ToArray()
  objetos     = $objetos.ToArray()
  sin_objeto  = $sinObjeto.ToArray()
  errores     = $errores.ToArray()
}
Write-Output (ConvertTo-Json $resultado -Depth 5)
exit 0
