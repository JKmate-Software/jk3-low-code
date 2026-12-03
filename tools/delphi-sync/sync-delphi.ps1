<#
.SYNOPSIS
  Sincroniza en solo lectura los .pas/.dfm del código Delphi desde JEDI VCS hacia DELPHI_SRC_PATH y,
  si hubo módulos nuevos o con otra versión, regenera el índice de SPs y formularios
  (indexar-delphi.ps1).

.DESCRIPTION
  Change ap-tarea-6583-delphi-donde-se-usa (design.md D1-D3, revisado 2026-12-03):
    - Lee DELPHI_SRC_PATH, JVCS_EXE, JVCS_SERVER, JVCS_USER y JVCS_PROYECTOS del .env del repo (una
      variable de entorno con el mismo nombre gana sobre .env). La password sale solo de la variable
      de entorno JVCS_PASSWORD (proceso o usuario): nunca de un archivo.
    - Aborta sin invocar jvcs si DELPHI_SRC_PATH falta, cae en la unidad virtual de ADA (Z:), está
      dentro del repo (o de otro checkout de instancia de appsettings.json de ADA) o tiene contenido
      que no generó este sync (el sync borra de ahí todo lo que no sea .pas/.dfm).
    - listproject por proyecto (jvcs 2.4.5: parámetros con "-", columnas de ancho fijo, NUL después
      del ID). Candidatos: módulos cuyo nombre termina en .pas/.dfm o está cortado ("...", extensión
      no visible), fuera de m:\configuraciones\. Aborta si los candidatos usan más de una letra de
      unidad o esa letra está ocupada en el equipo.
    - Incremental: solo pide los candidatos nuevos o con otra versión que en
      DELPHI_SRC_PATH\_indice\jvcs-estado.json (ID -> versión).
    - Mapea la letra con subst hacia DELPHI_SRC_PATH (try/finally) y corre jvcs -input con un
      archivo temporal en %TEMP% con "openproject <p>" y "getmodule <id> noprompt" (sin dest: escribe
      en la ruta completa guardada en el VCS); el archivo se borra al terminar. jvcs sale con 0 aunque
      un comando falle: los errores se detectan por "[Exception]" en la salida.
    - Borra de DELPHI_SRC_PATH todo lo que no sea .pas/.dfm (fuera de _indice) y guarda en el estado
      la versión de cada módulo bajado sin error, así no se vuelve a pedir.
    - Sin módulos para bajar: código 3 y no reindexa, salvo -ForzarIndice.
    - Log en DELPHI_SRC_PATH\_indice\sync.log, con la password enmascarada.

  Solo usa comandos de lectura del VCS (listproject, listprojects, openproject, getmodule sin dest):
  cualquier otro comando hace abortar el script antes de llamar a jvcs.

  Códigos de salida: 0 sincronizado (e indexado), 3 sin módulos para bajar (no se reindexó), 1 error
  de configuración o validación (no se llegó a sincronizar), 2 error de jvcs durante la descarga (el
  estado guarda lo bajado hasta ahí; no se reindexa), 4 falló el índice.

.PARAMETER ForzarIndice
  Reindexa aunque no haya módulos para bajar (p. ej. después de crear SPs en DESARROLLO).

.PARAMETER Limite
  Pide como máximo esta cantidad de módulos (pruebas). 0 = sin límite.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File <repo>\tools\delphi-sync\sync-delphi.ps1
#>
[CmdletBinding()]
param(
    [switch]$ForzarIndice,
    [int]$Limite = 0
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2

$CodigoSinCambios = 3
$ComandosPermitidos = '^(listproject|listprojects|openproject|getmodule \d+ noprompt)(\s|$)'
$ExtensionesCodigo = '(?i)\.(pas|dfm)$'
$RutasExcluidas = '(?i)^[a-z]:\\configuraciones\\'

$RepoPath = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..')).TrimEnd('\')
$script:LogPath = $null
$script:Password = $null

# --- utilidades -------------------------------------------------------------------------------

function Enmascarar([string]$Texto) {
    if ($script:Password -and $Texto) { return $Texto.Replace($script:Password, '****') }
    return $Texto
}

function Escribir-Log([string]$Mensaje, [string]$Nivel = 'INFO') {
    $linea = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Nivel, (Enmascarar $Mensaje)
    if ($Nivel -eq 'ERROR') { Write-Host $linea -ForegroundColor Red } else { Write-Host $linea }
    if ($script:LogPath) {
        [IO.File]::AppendAllText($script:LogPath, $linea + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
    }
}

function Abortar([string]$Mensaje, [int]$Codigo = 1) {
    Escribir-Log $Mensaje 'ERROR'
    exit $Codigo
}

function Leer-Env([string]$Ruta) {
    $h = @{}
    if (-not (Test-Path -LiteralPath $Ruta)) { return $h }
    foreach ($l in Get-Content -LiteralPath $Ruta -Encoding UTF8) {
        if ($l -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=(.*)$') { $h[$Matches[1]] = $Matches[2].Trim() }
    }
    return $h
}

function Valor([hashtable]$EnvArchivo, [string]$Nombre) {
    $v = [Environment]::GetEnvironmentVariable($Nombre, 'Process')
    if ($v) { return $v.Trim() }
    if ($EnvArchivo.ContainsKey($Nombre)) { return $EnvArchivo[$Nombre] }
    return ''
}

function Normalizar-Ruta([string]$Ruta) {
    return [IO.Path]::GetFullPath($Ruta).TrimEnd('\')
}

function Esta-Dentro([string]$Ruta, [string]$Base) {
    $p = Normalizar-Ruta $Ruta
    $b = Normalizar-Ruta $Base
    return ($p -ieq $b) -or $p.StartsWith($b + '\', [StringComparison]::OrdinalIgnoreCase)
}

# Unidad virtual y carpetas de checkout de ADA (appsettings.json), si está instalado.
function Leer-Ada {
    $r = [pscustomobject]@{ Montaje = 'Z:'; Repos = @() }
    $cfg = 'C:\jakemate\ADA_VFS\appsettings.json'
    if (Test-Path -LiteralPath $cfg) {
        try {
            $ada = Get-Content -Raw -Encoding UTF8 -LiteralPath $cfg | ConvertFrom-Json
            if ($ada.PSObject.Properties['MountPoint'] -and $ada.MountPoint) { $r.Montaje = "$($ada.MountPoint)".TrimEnd('\') }
            if ($ada.PSObject.Properties['JK3Instances']) {
                foreach ($i in @($ada.JK3Instances)) {
                    foreach ($p in $i.PSObject.Properties) {
                        if ($p.Value -and $p.Value.PSObject.Properties['SpecsPath'] -and $p.Value.SpecsPath) { $r.Repos += "$($p.Value.SpecsPath)" }
                    }
                    if ($i.PSObject.Properties['SpecsPath'] -and $i.SpecsPath) { $r.Repos += "$($i.SpecsPath)" }
                }
            }
        } catch { }
    }
    return $r
}

# Mapa letra -> destino de los subst activos ("Z:\: => D:\carpeta").
function Leer-Subst {
    $m = @{}
    foreach ($l in @(& subst.exe 2>$null)) {
        if ("$l" -match '^([A-Za-z]):\\:\s*=>\s*(.+)$') { $m[$Matches[1].ToUpper()] = $Matches[2].Trim() }
    }
    return $m
}

# --- jvcs -------------------------------------------------------------------------------------

# Corre jvcs con un archivo -input temporal que contiene solo comandos de lectura. Devuelve el código
# y la salida (con los NUL normalizados a espacio); el log solo lleva las líneas con [Exception].
function Invocar-Jvcs([string[]]$Comandos) {
    foreach ($c in $Comandos) {
        if ($c -notmatch $ComandosPermitidos) { Abortar "Comando de jvcs no permitido (el sync es de solo lectura): '$c'" }
    }
    $archivo = Join-Path $env:TEMP ("delphi-sync-{0}.jvcs" -f [guid]::NewGuid().ToString('N'))
    try {
        [IO.File]::WriteAllLines($archivo, $Comandos, (New-Object System.Text.UTF8Encoding($false)))
        $argumentos = @($script:Servidor, '-user', $script:Usuario, '-password', $script:Password, '-input', $archivo)
        $resumen = if ($Comandos.Count -le 3) { $Comandos -join ' ; ' } else { "$($Comandos[0]) ; ... ($($Comandos.Count) comandos)" }
        Escribir-Log ("jvcs: {0} {1}  [comandos: {2}]" -f $script:JvcsExe, ($argumentos -join ' '), $resumen)
        $prev = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
            $salida = @(& $script:JvcsExe @argumentos 2>&1 | ForEach-Object { "$_".Replace([string][char]0, ' ') })
            $codigo = $LASTEXITCODE
        } finally { $ErrorActionPreference = $prev }
        foreach ($l in $salida) { if ($l -match '\[Exception\]|^Exception ') { Escribir-Log "  | $l" 'WARN' } }
        Escribir-Log "jvcs terminó con código $codigo ($($salida.Count) líneas de salida)"
        return [pscustomobject]@{ Codigo = $codigo; Salida = $salida }
    } finally {
        Remove-Item -LiteralPath $archivo -Force -ErrorAction SilentlyContinue
    }
}

# Filas de listproject. Las columnas son de ancho fijo: se toman de la línea separadora "==== ====".
function Leer-Modulos([string[]]$Salida) {
    $mods = @()
    $cols = $null
    foreach ($l in $Salida) {
        if ($l -match '^=+( +=+)+\s*$') {
            $cols = @([regex]::Matches($l, '=+') | ForEach-Object { [pscustomobject]@{ Ini = $_.Index; Largo = $_.Length } })
            continue
        }
        if (-not $cols -or $cols.Count -lt 4 -or $l -notmatch '^\d+\s') { continue }
        $campo = {
            param($i)
            $c = $cols[$i]
            if ($l.Length -le $c.Ini) { return '' }
            return $l.Substring($c.Ini, [Math]::Min($c.Largo, $l.Length - $c.Ini)).Trim()
        }
        $mods += [pscustomobject]@{
            Id      = (& $campo 0)
            Ruta    = (& $campo 1)
            Nombre  = (& $campo 2)
            Version = (& $campo 3)
        }
    }
    return $mods
}

function Es-Candidato($Modulo) {
    if ($Modulo.Ruta -notmatch '^[A-Za-z]:\\' -or $Modulo.Ruta -match $RutasExcluidas) { return $false }
    return ($Modulo.Nombre -match $ExtensionesCodigo) -or ($Modulo.Nombre.EndsWith('...'))
}

# IDs con error en la salida de un -input: un [Exception] entre el eco "jvcs> getmodule <id>" y el
# siguiente eco. Devuelve los IDs que se ejecutaron sin error y los que fallaron.
function Resultado-Getmodule([string[]]$Salida) {
    $ok = New-Object System.Collections.Generic.List[string]
    $error_ = New-Object System.Collections.Generic.List[string]
    $actual = $null; $falla = $false
    $cerrar = { if ($actual) { if ($falla) { $error_.Add($actual) } else { $ok.Add($actual) } } }
    foreach ($l in $Salida) {
        if ($l -match '^jvcs>\s*(\S+)(?:\s+(\d+))?') {
            & $cerrar
            $actual = if ($Matches[1] -ieq 'getmodule') { $Matches[2] } else { $null }
            $falla = $false
            if ($Matches[1] -ieq 'openproject') { $script:OpenprojectEco = $true }
            continue
        }
        if ($l -match '\[Exception\]|^Exception ') {
            if ($actual) { $falla = $true } else { $script:ErrorFueraDeGetmodule = $l }
        }
    }
    & $cerrar
    return [pscustomobject]@{ Ok = $ok; Error = $error_ }
}

function Leer-Estado([string]$Ruta) {
    $h = @{}
    if (Test-Path -LiteralPath $Ruta) {
        $j = Get-Content -Raw -Encoding UTF8 -LiteralPath $Ruta | ConvertFrom-Json
        if ($j -and $j.PSObject.Properties['modulos']) {
            foreach ($p in $j.modulos.PSObject.Properties) { $h[$p.Name] = "$($p.Value)" }
        }
    }
    return $h
}

function Guardar-Estado([string]$Ruta, [hashtable]$Estado) {
    $ordenado = [ordered]@{}
    foreach ($k in ($Estado.Keys | Sort-Object { [int64]$_ })) { $ordenado[$k] = $Estado[$k] }
    $obj = [ordered]@{ fecha = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss'); modulos = $ordenado }
    [IO.File]::WriteAllText($Ruta, ($obj | ConvertTo-Json -Depth 3), (New-Object System.Text.UTF8Encoding($false)))
}

# --- 1. Configuración y validaciones sin red --------------------------------------------------

$envArchivo = Leer-Env (Join-Path $RepoPath '.env')
$ada = Leer-Ada

$destino = Valor $envArchivo 'DELPHI_SRC_PATH'
if (-not $destino) { Abortar 'DELPHI_SRC_PATH no está definida en .env: es la carpeta física donde queda el código Delphi (ver tools/delphi-sync/README.md).' }
if (-not [IO.Path]::IsPathRooted($destino) -or $destino -notmatch '^[A-Za-z]:\\') {
    Abortar "DELPHI_SRC_PATH='$destino' tiene que ser una ruta absoluta con letra de unidad (ej. D:\Desarrollo\_DelphiSrc)."
}
$destino = Normalizar-Ruta $destino
if (Esta-Dentro $destino $ada.Montaje) {
    Abortar "DELPHI_SRC_PATH='$destino' cae en la unidad virtual de ADA ($($ada.Montaje)): WinFsp corrompe escrituras masivas. Elegí una carpeta física fuera de $($ada.Montaje)."
}
foreach ($repo in (@($RepoPath) + $ada.Repos | Select-Object -Unique)) {
    if ($repo -and (Esta-Dentro $destino $repo)) {
        Abortar "DELPHI_SRC_PATH='$destino' está dentro del repo ($repo): el código Delphi no se versiona ni se proyecta en la unidad virtual. Elegí una carpeta fuera del repo."
    }
}

$indice = Join-Path $destino '_indice'
$estadoPath = Join-Path $indice 'jvcs-estado.json'
# El sync borra de DELPHI_SRC_PATH lo que no es .pas/.dfm: tiene que ser una carpeta exclusiva.
if ((Test-Path -LiteralPath $destino) -and -not (Test-Path -LiteralPath $estadoPath)) {
    $ajeno = @(Get-ChildItem -LiteralPath $destino -Force | Where-Object { $_.Name -ne '_indice' })
    if ($ajeno.Count -gt 0) {
        Abortar "DELPHI_SRC_PATH='$destino' ya tiene contenido que no generó este sync ($($ajeno[0].Name), ...): usá una carpeta vacía y exclusiva."
    }
}

$script:JvcsExe = Valor $envArchivo 'JVCS_EXE'
$script:Servidor = Valor $envArchivo 'JVCS_SERVER'
$script:Usuario = Valor $envArchivo 'JVCS_USER'
$proyectosCfg = Valor $envArchivo 'JVCS_PROYECTOS'
$script:Password = [Environment]::GetEnvironmentVariable('JVCS_PASSWORD', 'Process')
if (-not $script:Password) { $script:Password = [Environment]::GetEnvironmentVariable('JVCS_PASSWORD', 'User') }

if (-not $script:JvcsExe) { Abortar 'JVCS_EXE no está definida en .env (ruta completa de jvcs.exe).' }
if (-not (Test-Path -LiteralPath $script:JvcsExe -PathType Leaf)) { Abortar "JVCS_EXE='$($script:JvcsExe)' no existe (tiene que ser la ruta completa de jvcs.exe)." }
if ($script:Servidor -notmatch '^[^:\s]+:\d+$') { Abortar "JVCS_SERVER='$($script:Servidor)' tiene que tener la forma host:puerto." }
if (-not $script:Usuario) { Abortar 'JVCS_USER no está definida en .env (usuario JVCS de solo lectura).' }
if (-not $script:Password) { Abortar 'JVCS_PASSWORD no está definida como variable de entorno de usuario (nunca va en .env ni en archivos).' }
if (-not $proyectosCfg) { Abortar 'JVCS_PROYECTOS no está definida en .env (proyectos separados por coma).' }
if ($proyectosCfg -match '^(?i)group:') { Abortar "JVCS_PROYECTOS='$proyectosCfg': los project groups no están soportados (getmodule necesita el proyecto). Listá los proyectos separados por coma." }

$proyectos = @($proyectosCfg -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($proyectos.Count -eq 0) { Abortar "JVCS_PROYECTOS='$proyectosCfg' no tiene proyectos." }

# Recién acá se crea la carpeta destino y el log: la ruta ya está validada.
New-Item -ItemType Directory -Force -Path $indice | Out-Null
$script:LogPath = Join-Path $indice 'sync.log'
Escribir-Log "=== Sync Delphi -> $destino (servidor $($script:Servidor), usuario $($script:Usuario)) ==="

# --- 2. Módulos candidatos y letra de unidad --------------------------------------------------

$estado = Leer-Estado $estadoPath
$pendientes = @()   # objetos { Proyecto, Modulo }
$letras = @()
foreach ($p in $proyectos) {
    $r = Invocar-Jvcs @("listproject $p")
    if ($r.Codigo -ne 0 -or ($r.Salida -match '\[Exception\]')) { Abortar "listproject $p falló (código $($r.Codigo)): no se sincroniza nada." }
    $mods = @(Leer-Modulos $r.Salida)
    if ($mods.Count -eq 0) { Abortar "listproject $p no devolvió módulos reconocibles: revisar el formato de su salida y ajustar Leer-Modulos." }
    $cand = @($mods | Where-Object { Es-Candidato $_ })
    $letras += @($cand | ForEach-Object { $_.Ruta.Substring(0, 1).ToUpper() })
    $nuevos = @($cand | Where-Object { -not $estado.ContainsKey($_.Id) -or $estado[$_.Id] -ne $_.Version })
    Escribir-Log ("{0}: {1} módulos, {2} candidatos .pas/.dfm (o nombre cortado), {3} nuevos o con otra versión" -f $p, $mods.Count, $cand.Count, $nuevos.Count)
    foreach ($m in $nuevos) { $pendientes += [pscustomobject]@{ Proyecto = $p; Modulo = $m } }
}
$letras = @($letras | Select-Object -Unique)
if ($letras.Count -gt 1) {
    Abortar ("Los .pas/.dfm guardados en el VCS usan más de una unidad ({0}): el subst no alcanza (design.md D1)." -f ($letras -join ', '))
}
if ($Limite -gt 0 -and $pendientes.Count -gt $Limite) {
    Escribir-Log "Límite de prueba: se piden $Limite de $($pendientes.Count) módulos."
    $pendientes = @($pendientes | Select-Object -First $Limite)
}

if ($pendientes.Count -eq 0) {
    if (-not $ForzarIndice) {
        Escribir-Log 'Sin módulos nuevos ni con otra versión: no se reindexa (usar -ForzarIndice para reindexar igual).'
        exit $CodigoSinCambios
    }
    Escribir-Log 'Sin módulos para bajar; -ForzarIndice: se reindexa igual.'
} else {
    $letra = $letras[0]
    $unidad = "${letra}:"
    $substs = Leer-Subst
    if ($substs.ContainsKey($letra)) {
        if ((Normalizar-Ruta $substs[$letra]) -ieq $destino) {
            Escribir-Log "Quitando un subst $unidad colgado de una corrida anterior (apuntaba a $destino)."
            & subst.exe $unidad /d | Out-Null
        } else {
            Abortar "La letra $unidad (raíz guardada en el VCS) ya está mapeada con subst a '$($substs[$letra])'. Liberala para sincronizar."
        }
    }
    if (Test-Path -LiteralPath "$unidad\") {
        Abortar "La letra $unidad (raíz guardada en el VCS) está ocupada en este equipo. Liberala para sincronizar."
    }

    # --- 3. getmodule con subst ----------------------------------------------------------------

    $inicio = Get-Date
    $okTotal = 0; $errTotal = 0; $codigoJvcs = 0
    try {
        & subst.exe $unidad $destino | Out-Null
        if ($LASTEXITCODE -ne 0) { Abortar "No se pudo crear subst $unidad -> $destino (código $LASTEXITCODE)." }
        Escribir-Log "subst $unidad -> $destino"
        foreach ($grupoProy in ($pendientes | Group-Object Proyecto)) {
            $versiones = @{}
            foreach ($x in $grupoProy.Group) { $versiones[$x.Modulo.Id] = $x.Modulo.Version }
            $comandos = @("openproject $($grupoProy.Name)") + @($grupoProy.Group | ForEach-Object { "getmodule $($_.Modulo.Id) noprompt" })
            $script:ErrorFueraDeGetmodule = $null
            $r = Invocar-Jvcs $comandos
            $res = Resultado-Getmodule $r.Salida
            foreach ($id in $res.Ok) { if ($versiones.ContainsKey($id)) { $estado[$id] = $versiones[$id] } }
            $okTotal += $res.Ok.Count; $errTotal += $res.Error.Count
            if ($res.Error.Count -gt 0) { Escribir-Log ("{0}: getmodule con error en {1} módulos (IDs {2})" -f $grupoProy.Name, $res.Error.Count, (($res.Error | Select-Object -First 20) -join ', ')) 'WARN' }
            if ($r.Codigo -ne 0) { $codigoJvcs = $r.Codigo }
            if ($script:ErrorFueraDeGetmodule) { $codigoJvcs = 2; Escribir-Log "$($grupoProy.Name): error fuera de getmodule: $($script:ErrorFueraDeGetmodule)" 'ERROR' }
            $sinEco = $grupoProy.Group.Count - $res.Ok.Count - $res.Error.Count
            if ($sinEco -gt 0) { $codigoJvcs = 2; Escribir-Log "$($grupoProy.Name): $sinEco módulos no se llegaron a pedir (jvcs cortó antes)." 'ERROR' }
        }
    } finally {
        if ((Leer-Subst).ContainsKey($letra)) {
            & subst.exe $unidad /d | Out-Null
            Escribir-Log "subst $unidad quitado"
        }
        # Solo .pas/.dfm en DELPHI_SRC_PATH (los nombres cortados de listproject traen de todo).
        $borrados = 0
        Get-ChildItem -LiteralPath $destino -Recurse -File -Force |
            Where-Object { $_.Name -notmatch $ExtensionesCodigo -and -not $_.FullName.StartsWith($indice + '\', [StringComparison]::OrdinalIgnoreCase) } |
            ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force; $borrados++ }
        if ($borrados) { Escribir-Log "Borrados $borrados archivos que no son .pas/.dfm." }
        Guardar-Estado $estadoPath $estado
    }
    $duracion = [int]((Get-Date) - $inicio).TotalSeconds
    Escribir-Log "Descarga terminada en ${duracion}s: $okTotal módulos bajados, $errTotal con error."
    if ($codigoJvcs -ne 0) { Abortar "jvcs terminó con error (código $codigoJvcs): no se reindexa; la próxima corrida retoma lo que faltó." 2 }
    if ($errTotal -gt 0) { Escribir-Log "Hubo $errTotal módulos con error: se reintentan en la próxima corrida." 'WARN' }
}

# --- 4. Índice ---------------------------------------------------------------------------------

Escribir-Log 'Regenerando el índice (indexar-delphi.ps1)...'
$prev = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'indexar-delphi.ps1') -DelphiSrcPath $destino 2>&1 |
        ForEach-Object { Escribir-Log "  | $_" }
    $codigoIndice = $LASTEXITCODE
} finally { $ErrorActionPreference = $prev }
if ($codigoIndice -ne 0) { Abortar "indexar-delphi.ps1 terminó con código $codigoIndice." 4 }
Escribir-Log 'Índice regenerado.'
exit 0
