<#
.SYNOPSIS
  Genera el índice del código Delphi en DELPHI_SRC_PATH\_indice\: sp-usos.json, forms.json y meta.json.

.DESCRIPTION
  Change ap-tarea-6583-delphi-donde-se-usa (design.md D4, D5, D7):
    - Lista de SPs: SELECT TRIM(RDB$PROCEDURE_NAME) FROM RDB$PROCEDURES de DESARROLLO con isql
      (cliente Firebird del equipo), en una transacción READ ONLY. Host, puerto, base y usuario salen
      de los args de firebird-desarrollo en .mcp.json; la password, de la variable de entorno
      FIREBIRD_PASSWORD (proceso o usuario), pasada a isql por ISC_PASSWORD (no va en la línea de
      comando). Con -ListaSps se usa un archivo (un SP por línea) en lugar de la base.
    - Recorre cada .pas/.dfm una sola vez, tokenizando identificadores y cruzándolos contra el
      conjunto de SPs (palabra completa, sin distinguir mayúsculas: PROC_X_DET no cuenta como PROC_X).
    - sp-usos.json: SP -> apariciones (unidad, archivo, formulario, componente, línea, texto, proyecto).
      En .dfm, componente = object abierto más cercano y formulario = objeto raíz; en .pas,
      componente = método (procedure TFormX.Metodo) más cercano hacia arriba y formulario = la clase
      del método (o la del .dfm homónimo). Proyecto = carpeta de primer nivel bajo DELPHI_SRC_PATH.
    - forms.json: por cada .dfm, clase, nombre y Caption del objeto raíz, rutas .pas/.dfm y proyecto.
    - meta.json: fecha, cantidad de SPs, de archivos y de SPs con uso.
  Los archivos se escriben al final (temporal + reemplazo): un error no deja un índice a medias.
  Lee los fuentes como Windows-1252 (ANSI de Delphi).

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File tools\delphi-sync\indexar-delphi.ps1
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File tools\delphi-sync\indexar-delphi.ps1 -DelphiSrcPath D:\x -ListaSps D:\sps.txt
#>
[CmdletBinding()]
param(
    # Por defecto, DELPHI_SRC_PATH (variable de entorno o .env del repo).
    [string]$DelphiSrcPath,
    # Archivo con un SP por línea, en lugar de consultar DESARROLLO.
    [string]$ListaSps,
    # isql.exe a usar. Por defecto, el de mayor versión en Program Files\Firebird.
    [string]$IsqlExe
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2

$RepoPath = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..')).TrimEnd('\')
$Ansi = [Text.Encoding]::GetEncoding(1252)
$Utf8 = New-Object System.Text.UTF8Encoding($false)

function Leer-Env([string]$Ruta) {
    $h = @{}
    if (-not (Test-Path -LiteralPath $Ruta)) { return $h }
    foreach ($l in Get-Content -LiteralPath $Ruta -Encoding UTF8) {
        if ($l -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=(.*)$') { $h[$Matches[1]] = $Matches[2].Trim() }
    }
    return $h
}

# --- 1. Lista de SPs ---------------------------------------------------------------------------

function Leer-Sps-Isql {
    $mcp = Join-Path $RepoPath '.mcp.json'
    if (-not (Test-Path -LiteralPath $mcp)) { throw ".mcp.json no existe en ${RepoPath}: no se conocen los datos de firebird-desarrollo." }
    $srv = (Get-Content -Raw -Encoding UTF8 -LiteralPath $mcp | ConvertFrom-Json).mcpServers.'firebird-desarrollo'
    if (-not $srv) { throw '.mcp.json no declara firebird-desarrollo.' }
    $a = @($srv.args)
    $opt = @{}
    for ($i = 0; $i -lt $a.Count - 1; $i++) { if ("$($a[$i])" -like '--*') { $opt["$($a[$i])".TrimStart('-')] = "$($a[$i + 1])" } }
    foreach ($k in 'host', 'database', 'user') { if (-not $opt[$k]) { throw "firebird-desarrollo en .mcp.json no tiene --$k." } }
    $puerto = if ($opt['port']) { $opt['port'] } else { '3050' }
    $charset = if ($opt['charset']) { $opt['charset'] } else { 'ISO8859_1' }

    $clave = [Environment]::GetEnvironmentVariable('FIREBIRD_PASSWORD', 'Process')
    if (-not $clave) { $clave = [Environment]::GetEnvironmentVariable('FIREBIRD_PASSWORD', 'User') }
    if (-not $clave) { throw 'FIREBIRD_PASSWORD no está definida como variable de entorno de usuario.' }

    $exe = $IsqlExe
    if (-not $exe) {
        $exe = Get-ChildItem "$env:ProgramFiles\Firebird", "${env:ProgramFiles(x86)}\Firebird" -Recurse -Filter isql.exe -ErrorAction SilentlyContinue |
            Sort-Object { [regex]::Match($_.FullName, '\d+(_\d+)*').Value -replace '_', '.' -as [version] } -Descending |
            Select-Object -First 1 -ExpandProperty FullName
    }
    if (-not $exe -or -not (Test-Path -LiteralPath $exe)) { throw 'No se encontró isql.exe: instalá el cliente de Firebird o pasá -IsqlExe.' }

    $sql = Join-Path $env:TEMP ("indexar-delphi-{0}.sql" -f [guid]::NewGuid().ToString('N'))
    $prevUser = $env:ISC_USER; $prevPwd = $env:ISC_PASSWORD
    try {
        [IO.File]::WriteAllText($sql, "SET HEADING OFF;`r`nSET TRANSACTION READ ONLY;`r`nSELECT TRIM(RDB`$PROCEDURE_NAME) FROM RDB`$PROCEDURES;`r`nCOMMIT;`r`n", $Utf8)
        $env:ISC_USER = $opt['user']; $env:ISC_PASSWORD = $clave
        $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try {
            $salida = @(& $exe -q -ch $charset -i $sql "$($opt['host'])/${puerto}:$($opt['database'])" 2>&1 | ForEach-Object { "$_" })
            $codigo = $LASTEXITCODE
        } finally { $ErrorActionPreference = $prev }
        if ($codigo -ne 0) { throw "isql terminó con código ${codigo}: $(($salida | Select-Object -First 5) -join ' / ')" }
        return @($salida | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^[A-Za-z_][A-Za-z0-9_$]*$' })
    } finally {
        $env:ISC_USER = $prevUser; $env:ISC_PASSWORD = $prevPwd
        Remove-Item -LiteralPath $sql -Force -ErrorAction SilentlyContinue
    }
}

# --- 2. Utilidades de parseo -------------------------------------------------------------------

# Literal de Delphi: 'abc'#243'def' -> abcódef
function Decodificar-Literal([string]$Texto) {
    $sb = New-Object Text.StringBuilder
    foreach ($m in [regex]::Matches($Texto, "'((?:[^']|'')*)'|#(\d+)")) {
        if ($m.Groups[1].Success) { [void]$sb.Append($m.Groups[1].Value.Replace("''", "'")) }
        else { [void]$sb.Append([char][int]$m.Groups[2].Value) }
    }
    return $sb.ToString()
}

function Proyecto-De([string]$Relativa) {
    $partes = $Relativa -split '\\'
    if ($partes.Count -gt 1) { return $partes[0] }
    return ''
}

$ReIdent = New-Object regex '(?<![A-Za-z0-9_$])[A-Za-z_][A-Za-z0-9_$]*', 'Compiled'
$ReObjeto = New-Object regex '^\s*(?:object|inherited|inline)\s+(?:(\w+)\s*:\s*)?(\w+)', 'Compiled, IgnoreCase'
$ReItem = New-Object regex '^\s*item\s*$', 'Compiled, IgnoreCase'
$ReEnd = New-Object regex '^\s*end\s*$', 'Compiled, IgnoreCase'
$ReCaption = New-Object regex '^\s*Caption\s*=\s*(.+)$', 'Compiled, IgnoreCase'
$ReMetodo = New-Object regex '^\s*(?:class\s+)?(?:procedure|function|constructor|destructor)\s+([A-Za-z_]\w*)\.([A-Za-z_][\w.]*)', 'Compiled, IgnoreCase'

# --- 3. Recorrido ------------------------------------------------------------------------------

if (-not $DelphiSrcPath) {
    $DelphiSrcPath = [Environment]::GetEnvironmentVariable('DELPHI_SRC_PATH', 'Process')
    if (-not $DelphiSrcPath) { $DelphiSrcPath = (Leer-Env (Join-Path $RepoPath '.env'))['DELPHI_SRC_PATH'] }
}
if (-not $DelphiSrcPath) { Write-Error 'DELPHI_SRC_PATH no está definida (.env o -DelphiSrcPath).'; exit 1 }
$raiz = [IO.Path]::GetFullPath($DelphiSrcPath).TrimEnd('\')
if (-not (Test-Path -LiteralPath $raiz -PathType Container)) { Write-Error "DELPHI_SRC_PATH='$raiz' no existe."; exit 1 }
$indice = Join-Path $raiz '_indice'
New-Item -ItemType Directory -Force -Path $indice | Out-Null

try {
    if ($ListaSps) {
        $sps = @(Get-Content -LiteralPath $ListaSps -Encoding UTF8 | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        $origen = "archivo $ListaSps"
    } else {
        $sps = Leer-Sps-Isql
        $origen = 'RDB$PROCEDURES de DESARROLLO (isql)'
    }
} catch { Write-Error "No se pudo obtener la lista de SPs: $($_.Exception.Message)"; exit 1 }
if ($sps.Count -eq 0) { Write-Error 'La lista de SPs está vacía.'; exit 1 }
$conjunto = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
foreach ($s in $sps) { [void]$conjunto.Add($s.ToUpperInvariant()) }
Write-Host "SPs: $($conjunto.Count) ($origen)"

$archivos = @(Get-ChildItem -LiteralPath $raiz -Recurse -File -Include *.pas, *.dfm -ErrorAction SilentlyContinue |
        Where-Object { -not $_.FullName.StartsWith($indice + '\', [StringComparison]::OrdinalIgnoreCase) })
Write-Host "Archivos .pas/.dfm: $($archivos.Count)"

$usos = @{}       # SP -> List de apariciones
$forms = New-Object System.Collections.Generic.List[object]
$claseDfm = @{}   # ruta sin extensión -> clase raíz del .dfm

function Agregar-Uso([string]$Sp, $Uso) {
    if (-not $usos.ContainsKey($Sp)) { $usos[$Sp] = New-Object System.Collections.Generic.List[object] }
    $usos[$Sp].Add($Uso)
}

# .dfm primero, para conocer la clase del formulario de cada .pas homónimo.
$ordenados = @($archivos | Sort-Object @{ Expression = { if ($_.Extension -ieq '.dfm') { 0 } else { 1 } } }, FullName)
foreach ($f in $ordenados) {
    $rel = $f.FullName.Substring($raiz.Length + 1)
    $proyecto = Proyecto-De $rel
    $unidad = [IO.Path]::GetFileNameWithoutExtension($f.Name)
    $base = $f.FullName.Substring(0, $f.FullName.Length - $f.Extension.Length)
    try { $lineas = [IO.File]::ReadAllLines($f.FullName, $Ansi) }
    catch { Write-Warning "No se pudo leer ${rel}: $($_.Exception.Message)"; continue }
    $esDfm = $f.Extension -ieq '.dfm'

    $pila = New-Object System.Collections.Generic.List[object]   # objetos abiertos (.dfm)
    $raizNombre = ''; $raizClase = ''; $caption = $null
    $metodoActual = ''; $claseMetodo = ''
    $vistos = New-Object 'System.Collections.Generic.HashSet[string]'

    for ($n = 0; $n -lt $lineas.Count; $n++) {
        $l = $lineas[$n]
        if ($esDfm) {
            $mo = $ReObjeto.Match($l)
            if ($mo.Success) {
                $o = [pscustomobject]@{ Nombre = $mo.Groups[1].Value; Clase = $mo.Groups[2].Value; Item = $false }
                if ($pila.Count -eq 0 -and -not $raizClase) { $raizNombre = $o.Nombre; $raizClase = $o.Clase }
                $pila.Add($o)
            } elseif ($ReItem.IsMatch($l)) {
                $pila.Add([pscustomobject]@{ Nombre = ''; Clase = ''; Item = $true })
            } elseif ($ReEnd.IsMatch($l)) {
                if ($pila.Count -gt 0) { $pila.RemoveAt($pila.Count - 1) }
            } elseif ($null -eq $caption -and $pila.Count -eq 1) {
                $mc = $ReCaption.Match($l)
                if ($mc.Success) { $caption = Decodificar-Literal $mc.Groups[1].Value }
            }
        } else {
            $mm = $ReMetodo.Match($l)
            if ($mm.Success) { $claseMetodo = $mm.Groups[1].Value; $metodoActual = "$($mm.Groups[1].Value).$($mm.Groups[2].Value)" }
        }

        foreach ($t in $ReIdent.Matches($l)) {
            $sp = $t.Value.ToUpperInvariant()
            if (-not $conjunto.Contains($sp) -or -not $vistos.Add("$sp|$n")) { continue }
            if ($esDfm) {
                $comp = ''
                for ($k = $pila.Count - 1; $k -ge 0; $k--) { if (-not $pila[$k].Item) { $comp = $pila[$k].Nombre; break } }
                $form = $raizClase
            } else {
                $comp = $metodoActual
                $form = if ($claseMetodo) { $claseMetodo } elseif ($claseDfm.ContainsKey($base)) { $claseDfm[$base] } else { '' }
            }
            $texto = $l.Trim()
            if ($texto.Length -gt 200) { $texto = $texto.Substring(0, 200) + '...' }
            Agregar-Uso $sp ([ordered]@{
                    unidad = $unidad; archivo = $rel; formulario = $form; componente = $comp
                    linea = $n + 1; texto = $texto; proyecto = $proyecto
                })
        }
    }

    if ($esDfm -and $raizClase) {
        $claseDfm[$base] = $raizClase
        $pas = "$base.pas"
        $forms.Add([ordered]@{
                clase = $raizClase; nombre = $raizNombre
                caption = $(if ($null -ne $caption) { $caption } else { '' })
                pas = $(if (Test-Path -LiteralPath $pas) { $pas.Substring($raiz.Length + 1) } else { '' })
                dfm = $rel; proyecto = $proyecto
            })
    }
}

# --- 4. Escritura ------------------------------------------------------------------------------

$spUsos = [ordered]@{}
foreach ($k in ($usos.Keys | Sort-Object)) { $spUsos[$k] = @($usos[$k].ToArray()) }
$meta = [ordered]@{
    fecha = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss'); origenSps = $origen
    sps = $conjunto.Count; archivos = $archivos.Count; spsConUso = $spUsos.Count; formularios = $forms.Count
}

$salidas = [ordered]@{
    'sp-usos.json' = (ConvertTo-Json -InputObject $spUsos -Depth 6)
    'forms.json'   = (ConvertTo-Json -InputObject @($forms.ToArray()) -Depth 4)
    'meta.json'    = (ConvertTo-Json -InputObject $meta -Depth 3)
}
foreach ($nombre in $salidas.Keys) { [IO.File]::WriteAllText((Join-Path $indice "$nombre.tmp"), $salidas[$nombre], $Utf8) }
foreach ($nombre in $salidas.Keys) { Move-Item -LiteralPath (Join-Path $indice "$nombre.tmp") -Destination (Join-Path $indice $nombre) -Force }
Write-Host "Índice: $($spUsos.Count) SPs con uso, $($forms.Count) formularios -> $indice"
exit 0
