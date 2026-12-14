<#
.SYNOPSIS
  Inicializa o actualiza el entorno de trabajo de un checkout de jk3-low-code (una instancia JK3).

.DESCRIPTION
  Automatiza el "Setup inicial" y la sección "MCP servers" del README:
    - requisitos (git, gh, node, OpenSpec, WinFsp, ADA y aviso si su versión es < 1.5.1, < 1.9.0 o < 1.11.0) y git config
      windows.appendAtomically=false (solo necesario con ADA < 1.5.1; se aplica igual)
    - clon del repo (Inicializar) o git pull --ff-only (si hay commits nuevos)
    - fork mcpFirebird: compilado del último GitHub Release + npm ci --omit=dev (o, si la carpeta
      es un clon con .git, git pull + npm install + npm run build), versión mínima
    - .env (DEV_INITIALS, REPO_REAL_PATH, JKMATE_COD_DESARROLLADOR), registro de bases de clientes + hardlink en .config-local\
    - migraciones de jkmate-archive: login de sesión de firebird-desarrollo (FIREBIRD_LOGIN_*) y
      ClienteFlutterMigraciones 1.3.0+ (CF_MIGRACIONES_EXE, CF_MIGRACIONES_CONEXION en .env)
    - git.ignoredRepositories en los settings de usuario de VS Code (el repo visto por la unidad
      virtual; solo necesario con ADA < 1.5.1, se aplica igual)
    - .mcp.json (jk3-<Instancia>, firebird-desarrollo, firebird-clientes) con los datos de
      appsettings.json de ADA, y enabledMcpjsonServers, el permiso de buscar_formulario_vcs y
      DELPHI_SRC_PATH de .env (código Delphi, opcional) en permissions.additionalDirectories de
      .claude\settings.local.json
    - variables de usuario con passwords (se piden ocultas, nunca se escriben en archivos)
    - plugin convenciones-jkmate y, con -ConPlaywright, el toolchain E2E

  Es idempotente: solo toca lo que falta o difiere, y cada cambio pide confirmación (salvo -Si).
  Nunca pisa un archivo existente sin mostrar la diferencia antes. Se corre siempre contra la
  carpeta real del repo: aborta si la ruta cae en la unidad virtual de ADA (npm y git corrompen
  archivos a través de WinFsp).

  Modos:
    Inicializar  crea lo que falta, incluido el clon del repo.
    Actualizar   además trae commits nuevos y actualiza marketplace/plugin. Exige el clon existente.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File D:\Desarrollo\_Repos\Jk3OpenSpec\tools\setup-entorno.ps1 -Modo Inicializar -Instancia DESARROLLO

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File D:\Desarrollo\_Repos\Jk3OpenSpec\tools\setup-entorno.ps1 -SoloVerificar
#>
[CmdletBinding()]
param(
    [ValidateSet('Inicializar', 'Actualizar')]
    [string]$Modo = 'Actualizar',

    # Alias de la instancia en JK3Instances de appsettings.json de ADA.
    [string]$Instancia = 'DESARROLLO',

    # Carpeta real del clon. Por defecto, SpecsPath de la instancia en appsettings.json.
    [string]$RepoPath,

    # Carpeta del fork mcpFirebird (compilado del release, o clon con .git para quien lo desarrolla).
    # Por defecto, la que ya usa .mcp.json o <padre del repo>\mcpFirebird.
    [string]$McpFirebirdPath,

    # Registro de bases de clientes. Por defecto, el que ya usa .mcp.json o %USERPROFILE%\.jkmate\bases-firebird.json.
    [string]$RegistroBases,

    # DEV_INITIALS para un .env nuevo (si falta, se pregunta).
    [string]$Iniciales,

    # JKMATE_COD_DESARROLLADOR para .env, si está vacío (si falta, se pregunta).
    [string]$CodDesarrollador,

    [string]$AdaPath = 'C:\jakemate\ADA_VFS',

    [switch]$ConPlaywright,
    [switch]$SinPlugin,

    # Solo informa qué haría, sin cambiar nada.
    [switch]$SoloVerificar,

    # Aplica los cambios sin pedir confirmación uno por uno (las passwords se piden igual).
    [switch]$Si
)

$ErrorActionPreference = 'Stop'

$RepoUrl = 'JKmate-Software/jk3-low-code'
$McpFirebirdRepo = 'JKmate-Software/mcpFirebird'
# 3.1.0: parámetro change de execute-query y login de sesión (trazabilidad de DDL para las migraciones).
$McpFirebirdMinimo = [version]'3.1.0'
# Modo consola --subir (con --dry-run), que usa jkmate-archive para subir la migración del change, y
# --pendientes (1.3.0), que usan jkmate-explore/propose/apply para avisar de migraciones sin aplicar.
$CfmMinimo = [version]'1.3.0'
$CfmRutaDefecto = Join-Path $env:LOCALAPPDATA 'Programs\Cliente de Migraciones\cliente_flutter_migraciones.exe'
$Marketplace = 'Jk3PluginClaude'
$MarketplaceRepo = 'JKmate-Software/Jk3-plugin-claude'
$Plugin = 'convenciones-jkmate@Jk3PluginClaude'

$script:Cambios = New-Object System.Collections.Generic.List[string]
$script:Pendientes = New-Object System.Collections.Generic.List[string]
$script:Omitidos = New-Object System.Collections.Generic.List[string]
$script:Avisos = New-Object System.Collections.Generic.List[string]
$script:Errores = New-Object System.Collections.Generic.List[string]
$script:ReiniciarSesion = $false
$script:SpecsPathDistinto = $false
$script:CfmConfigurado = $false

# --- Helpers ---------------------------------------------------------------------------------

function Escribir-Seccion([string]$Titulo) {
    Write-Host ''
    Write-Host "== $Titulo ==" -ForegroundColor Cyan
}

function Ok([string]$Mensaje) { Write-Host "  [ok] $Mensaje" -ForegroundColor Green }

function Aviso([string]$Mensaje) {
    Write-Host "  [!] $Mensaje" -ForegroundColor Yellow
    $script:Avisos.Add($Mensaje)
}

function Falla([string]$Mensaje) {
    Write-Host "  [x] $Mensaje" -ForegroundColor Red
    $script:Errores.Add($Mensaje)
}

# Ejecuta un cambio según el modo: -SoloVerificar lo anota, sin -Si pide confirmación.
# Devuelve $true solo si el cambio se aplicó sin errores.
function Aplicar([string]$Descripcion, [scriptblock]$Accion) {
    if ($SoloVerificar) {
        Write-Host "  [pendiente] $Descripcion" -ForegroundColor DarkYellow
        $script:Pendientes.Add($Descripcion)
        return $false
    }
    if (-not $Si) {
        $r = Read-Host "  ¿$Descripcion? (s/N)"
        if ($r -notmatch '^[sSyY]') {
            Write-Host "  [omitido] $Descripcion"
            $script:Omitidos.Add($Descripcion)
            return $false
        }
    }
    try {
        & $Accion | Out-Host
        Write-Host "  [hecho] $Descripcion" -ForegroundColor Green
        $script:Cambios.Add($Descripcion)
        return $true
    } catch {
        Falla "$Descripcion -> $($_.Exception.Message)"
        return $false
    }
}

# Corre un ejecutable capturando stdout+stderr, sin cortar el script si falla.
function Probar-Nativo([string]$Exe, [string[]]$Argumentos) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $salida = & $Exe @Argumentos 2>&1 | ForEach-Object { "$_" } | Out-String
        return [pscustomobject]@{ Codigo = $LASTEXITCODE; Salida = $salida.Trim() }
    } catch {
        return [pscustomobject]@{ Codigo = -1; Salida = $_.Exception.Message }
    } finally {
        $ErrorActionPreference = $prev
    }
}

# Corre un ejecutable mostrando su salida; lanza si termina con código distinto de 0.
function Invocar-Nativo([string]$Exe, [string[]]$Argumentos) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $Exe @Argumentos | Out-Host
        $codigo = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    if ($codigo -ne 0) { throw "$Exe $($Argumentos -join ' ') terminó con código $codigo" }
}

function Leer-Json([string]$Ruta) {
    return (Get-Content -Raw -Encoding UTF8 -LiteralPath $Ruta | ConvertFrom-Json)
}

# UTF-8 sin BOM: node (mcpFirebird) y Claude Code leen estos JSON.
function Escribir-Texto([string]$Ruta, [string]$Texto) {
    $dir = Split-Path -Parent $Ruta
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [IO.File]::WriteAllText($Ruta, $Texto.TrimEnd() + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
}

function Escribir-Json([string]$Ruta, $Objeto) {
    Escribir-Texto $Ruta ($Objeto | ConvertTo-Json -Depth 20)
}

function Normalizar-Ruta([string]$Ruta) {
    return [IO.Path]::GetFullPath($Ruta).TrimEnd('\')
}

function En-UnidadVirtual([string]$Ruta) {
    if (-not $script:Montaje) { return $false }
    $p = Normalizar-Ruta $Ruta
    return ($p -ieq $script:Montaje) -or $p.StartsWith($script:Montaje + '\', [StringComparison]::OrdinalIgnoreCase)
}

function Leer-Env([string]$Ruta) {
    $h = [ordered]@{}
    foreach ($l in Get-Content -LiteralPath $Ruta -Encoding UTF8) {
        if ($l -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=(.*)$') { $h[$Matches[1]] = $Matches[2].Trim() }
    }
    return $h
}

# Reemplaza CLAVE=... en .env, o la agrega al final si no está.
function Fijar-ClaveEnv([string]$Ruta, [string]$Clave, [string]$Valor) {
    $hay = $false
    $lineas = @(Get-Content -LiteralPath $Ruta -Encoding UTF8 | ForEach-Object {
            if ($_ -match "^\s*$Clave\s*=") { $hay = $true; "$Clave=$Valor" } else { $_ }
        })
    if (-not $hay) { $lineas += "$Clave=$Valor" }
    Escribir-Texto $Ruta ($lineas -join "`r`n")
}

function Probar-Puerto([string]$Equipo, [int]$Puerto) {
    $cliente = New-Object System.Net.Sockets.TcpClient
    try {
        $intento = $cliente.BeginConnect($Equipo, $Puerto, $null, $null)
        if (-not $intento.AsyncWaitHandle.WaitOne(2000)) { return $false }
        $cliente.EndConnect($intento)
        return $true
    } catch {
        return $false
    } finally {
        $cliente.Close()
    }
}

# git fetch + pull --ff-only si hay commits nuevos. Devuelve $true si trajo commits.
function Sincronizar-Clon([string]$Ruta, [string]$Nombre) {
    $r = Probar-Nativo git @('-C', $Ruta, 'fetch', '--quiet')
    if ($r.Codigo -ne 0) { Aviso "${Nombre}: git fetch falló ($($r.Salida))"; return $false }
    $upstream = Probar-Nativo git @('-C', $Ruta, 'rev-parse', '--abbrev-ref', '@{u}')
    if ($upstream.Codigo -ne 0) { Aviso "${Nombre}: la rama actual no tiene upstream, no se actualiza."; return $false }
    $conteo = (Probar-Nativo git @('-C', $Ruta, 'rev-list', '--left-right', '--count', 'HEAD...@{u}')).Salida -split '\s+'
    $adelante = [int]$conteo[0]
    $atras = [int]$conteo[1]
    $sucios = @((Probar-Nativo git @('-C', $Ruta, 'status', '--porcelain')).Salida -split "`r?`n" | Where-Object { $_ }).Count
    if ($atras -eq 0) {
        Ok "$Nombre al día con $($upstream.Salida) ($adelante commit(s) locales sin pushear, $sucios archivo(s) con cambios)"
        return $false
    }
    if ($sucios -gt 0) {
        Aviso "$Nombre tiene $sucios archivo(s) con cambios sin commitear: el pull --ff-only se frena si alguno choca con lo que viene."
    }
    if ($adelante -gt 0) {
        Aviso "$Nombre tiene $adelante commit(s) locales y $atras remotos: no es fast-forward, hacé el pull/rebase a mano."
        return $false
    }
    return (Aplicar "Traer $atras commit(s) nuevos en $Nombre (git pull --ff-only)" {
        Invocar-Nativo git @('-C', $Ruta, 'pull', '--ff-only')
    })
}

function Mostrar-Resumen {
    Escribir-Seccion 'Resumen'
    $listas = @(
        @{ Titulo = 'Cambios aplicados'; Items = $script:Cambios; Color = 'Green' },
        @{ Titulo = 'Pendientes (corrida con -SoloVerificar)'; Items = $script:Pendientes; Color = 'DarkYellow' },
        @{ Titulo = 'Omitidos'; Items = $script:Omitidos; Color = 'Gray' },
        @{ Titulo = 'Avisos'; Items = $script:Avisos; Color = 'Yellow' },
        @{ Titulo = 'Errores'; Items = $script:Errores; Color = 'Red' }
    )
    foreach ($l in $listas) {
        if ($l.Items.Count -eq 0) { continue }
        Write-Host "$($l.Titulo):" -ForegroundColor $l.Color
        foreach ($i in $l.Items) { Write-Host "  - $i" }
    }
    if (($script:Cambios.Count + $script:Pendientes.Count + $script:Avisos.Count + $script:Errores.Count) -eq 0) {
        Write-Host 'Todo en orden, no hizo falta cambiar nada.' -ForegroundColor Green
    }

    Write-Host ''
    Write-Host 'Pasos manuales:' -ForegroundColor Cyan
    if ($script:ReiniciarSesion) {
        Write-Host '  - Reiniciar VS Code / Claude Code para que tome .mcp.json, las variables de entorno, el plugin y git.ignoredRepositories.'
    }
    Write-Host "  - En Claude Code, /mcp: tienen que figurar conectados jk3-$Instancia, firebird-desarrollo y firebird-clientes."
    Write-Host '    Probar SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE en firebird-desarrollo y en firebird-clientes con base: "<alias>".'
    Write-Host '  - Si todavía no lo hiciste, autorizar el conector tickets-jkmate-mcp en la configuración de conectores de claude.ai.'
    if ($script:CfmConfigurado) {
        Write-Host '  - En ClienteFlutterMigraciones, iniciar sesión en modo Individual con la conexión de CF_MIGRACIONES_CONEXION y'
        Write-Host '    guardarla: la subida por consola de jkmate-archive la usa (sin ella devuelve sin_sesion).'
    }
    if ($script:SpecsPathDistinto) {
        Write-Host "  - Ajustar SpecsPath de la instancia $Instancia en appsettings.json de ADA (configuración de ADA, el script no la toca)."
    }
}

function Terminar {
    Mostrar-Resumen
    Pop-Location -ErrorAction SilentlyContinue
    if ($script:Errores.Count -gt 0) { exit 1 }
    exit 0
}

# Nada corre con la unidad virtual como directorio de trabajo.
Push-Location $env:USERPROFILE

# --- 0. Configuración de ADA -----------------------------------------------------------------

Escribir-Seccion "Entorno (modo $Modo, instancia $Instancia)"
if ($SoloVerificar) { Write-Host '  Corrida de solo verificación: no se cambia nada.' }

$appsettings = Join-Path $AdaPath 'appsettings.json'
if (-not (Test-Path -LiteralPath $appsettings)) {
    Falla "No existe $appsettings. Instalá ADA (ADA-JK3-FS) antes de correr este script, o pasá -AdaPath."
    Terminar
}
$ada = Leer-Json $appsettings
$inst = @($ada.JK3Instances) | Where-Object { $_.Alias -ieq $Instancia } | Select-Object -First 1
if (-not $inst) {
    $aliases = (@($ada.JK3Instances) | ForEach-Object { $_.Alias }) -join ', '
    Falla "La instancia '$Instancia' no está en JK3Instances de $appsettings (hay: $aliases). Dala de alta en ADA primero."
    Terminar
}
Ok "Instancia ${Instancia}: base $($inst.DbHost):$($inst.DbDatabase) ($($inst.DbCharset))"

$script:Montaje = $null
if ($ada.MountPoint) { $script:Montaje = "$($ada.MountPoint)".TrimEnd('\') }
$adaExe = $ada.McpServers.AdaExePath
if (-not $adaExe) { $adaExe = Join-Path $AdaPath 'ADA-JK3-FS.exe' }

if (-not $RepoPath) { $RepoPath = $inst.SpecsPath }
if (-not $RepoPath) {
    Falla "La instancia $Instancia no tiene SpecsPath en appsettings.json: pasá -RepoPath con la carpeta real del clon."
    Terminar
}
$RepoPath = Normalizar-Ruta $RepoPath
if (En-UnidadVirtual $RepoPath) {
    Falla "$RepoPath está en la unidad virtual de ADA ($($script:Montaje)). Pasá la carpeta real del clon (ej. D:\Desarrollo\_Repos\Jk3OpenSpec)."
    Terminar
}
if ($inst.SpecsPath -and ((Normalizar-Ruta $inst.SpecsPath) -ine $RepoPath)) {
    Aviso "SpecsPath de $Instancia en ADA es '$($inst.SpecsPath)', distinto de -RepoPath '$RepoPath'."
    $script:SpecsPathDistinto = $true
}
Ok "Clon real: $RepoPath"

# --- 1. Requisitos ---------------------------------------------------------------------------

Escribir-Seccion 'Requisitos'
foreach ($c in @('git', 'gh', 'node')) {
    if (Get-Command $c -ErrorAction SilentlyContinue) { Ok "$c instalado" } else { Falla "Falta $c en el PATH." }
}
if (Get-Command node -ErrorAction SilentlyContinue) {
    $vNode = [version]((Probar-Nativo node @('--version')).Salida.TrimStart('v'))
    if ($vNode.Major -lt 18) { Falla "Node $vNode es viejo: se necesita 18 o superior." } else { Ok "Node $vNode" }
    # CLI que usan los skills openspec-* y jkmate-*; el repo ya está inicializado (no correr openspec init).
    if (Get-Command openspec -ErrorAction SilentlyContinue) {
        Ok "OpenSpec $((Probar-Nativo openspec.cmd @('--version')).Salida)"
    } else {
        $okOpenSpec = Aplicar 'Instalar OpenSpec (npm install -g @fission-ai/openspec@latest)' {
            Invocar-Nativo npm.cmd @('install', '-g', '@fission-ai/openspec@latest')
        }
        if (-not $okOpenSpec -and -not $SoloVerificar) { Aviso 'Sin el CLI openspec no funcionan los skills openspec-* ni jkmate-*.' }
    }
}
if (Get-Command gh -ErrorAction SilentlyContinue) {
    if ((Probar-Nativo gh @('auth', 'status')).Codigo -eq 0) { Ok 'gh autenticado' } else { Falla 'gh no está autenticado: corré gh auth login.' }
}
$winfsp = Join-Path ${env:ProgramFiles(x86)} 'WinFsp\bin\winfsp-x64.dll'
if (Test-Path -LiteralPath $winfsp) { Ok 'WinFsp instalado' } else { Aviso "No encontré WinFsp ($winfsp): ADA lo necesita para montar la unidad virtual." }
if (Test-Path -LiteralPath $adaExe) { Ok "ADA: $adaExe" } else { Falla "No existe $adaExe." }
# Versión de ADA: desde 1.5.1 el append por shell sobre Z: funciona y el repo ya no tiene hook que lo
# bloquee. Con un ADA anterior el append borra código sin error. Solo avisa, nunca falla.
$adaRelease = Join-Path $AdaPath 'ada-release.json'
$adaVersion = $null
try { $adaVersion = [version](Get-Content -LiteralPath $adaRelease -Raw -ErrorAction Stop | ConvertFrom-Json).version } catch { }
$detalleVersion = if ($adaVersion) { "ADA $adaVersion" } else { "No pude leer la versión de ADA ($adaRelease)" }
if ($adaVersion -and $adaVersion -ge [version]'1.5.1') {
    if ($adaVersion -ge [version]'1.9.0') { Ok "ADA $adaVersion" }
} else {
    Aviso "$detalleVersion`: con un ADA anterior a 1.5.1 el append por shell sobre Z: borra código sin error y nada lo bloquea. Instalá el release 1.5.1 o superior."
}
# Desde 1.8.0, jk3-<Instancia> trae las tools de VCS de formularios con autorización previa para tomar
# (skills jkmate-form-checkout / jkmate-form-catalogo); los skills asumen el comportamiento de 1.9.0
# (listado de Forms\ tras crear, liberar con resultado por base, y enviar que sube las dependencias
# tomadas y libera todo, como el IDE). Solo avisa, nunca falla.
if (-not ($adaVersion -and $adaVersion -ge [version]'1.9.0')) {
    Aviso "$detalleVersion`: con un ADA anterior a 1.9.0, jk3-$Instancia no trae (o trae con un comportamiento anterior: enviar no sube las dependencias ni libera) las tools para solicitar autorización, tomar, enviar y liberar formularios desde el agente (jkmate-form-checkout). Instalá el release 1.9.0 o superior."
}
# Desde 1.11.0, jk3-<Instancia> trae las tools de VCS de métodos de webservice y browsers (skill
# jkmate-dep-checkout). Aviso separado del de 1.9.0: el flujo de formularios no lo necesita. Solo
# avisa, nunca falla.
if (-not ($adaVersion -and $adaVersion -ge [version]'1.11.0')) {
    Aviso "$detalleVersion`: con un ADA anterior a 1.11.0, jk3-$Instancia no trae las tools para tomar y enviar webservices y browsers desde el agente (jkmate-dep-checkout). Instalá el release 1.11.0 o superior."
}
$hayClaude = [bool](Get-Command claude -ErrorAction SilentlyContinue)
if ($hayClaude) { Ok 'Claude Code CLI instalado' } else { Aviso 'No encontré el CLI claude en el PATH: se saltea el paso del plugin.' }
if ($script:Errores.Count -gt 0) { Terminar }

# --- 2. Git global ---------------------------------------------------------------------------

Escribir-Seccion 'Git'
$append = (Probar-Nativo git @('config', '--global', '--get', 'windows.appendAtomically')).Salida
if ($append -ieq 'false') {
    Ok 'windows.appendAtomically = false'
} else {
    Aplicar 'Configurar git --global windows.appendAtomically false (solo necesario con ADA < 1.5.1: evita índices corruptos sobre WinFsp)' {
        Invocar-Nativo git @('config', '--global', 'windows.appendAtomically', 'false')
    } | Out-Null
}

# --- 3. Repo ---------------------------------------------------------------------------------

Escribir-Seccion 'Repo jk3-low-code'
$esClon = Test-Path -LiteralPath (Join-Path $RepoPath '.git')
if (-not $esClon) {
    $vacio = -not (Test-Path -LiteralPath $RepoPath) -or -not (Get-ChildItem -LiteralPath $RepoPath -Force | Select-Object -First 1)
    if (-not $vacio) {
        Falla "$RepoPath existe, no está vacío y no es un clon de git."
    } elseif ($Modo -eq 'Actualizar') {
        Falla "No existe el clon en $RepoPath. Corré con -Modo Inicializar."
    } else {
        Aplicar "Clonar $RepoUrl en $RepoPath" { Invocar-Nativo gh @('repo', 'clone', $RepoUrl, $RepoPath) } | Out-Null
    }
} else {
    $remoto = (Probar-Nativo git @('-C', $RepoPath, 'remote', 'get-url', 'origin')).Salida
    if ($remoto -notmatch 'jk3-low-code') { Aviso "El origin de $RepoPath es '$remoto', no jk3-low-code." }
    $antes = (Probar-Nativo git @('-C', $RepoPath, 'rev-parse', 'HEAD')).Salida
    if (Sincronizar-Clon $RepoPath 'jk3-low-code') {
        $cambioScript = (Probar-Nativo git @('-C', $RepoPath, 'diff', '--name-only', $antes, 'HEAD', '--', 'tools/setup-entorno.ps1')).Salida
        if ($cambioScript) { Aviso 'El pull trajo una versión nueva de este script: volvé a correrlo para aplicar sus pasos nuevos.' }
    }
}
if (-not (Test-Path -LiteralPath (Join-Path $RepoPath '.git'))) {
    Aviso 'Sin clon del repo no se pueden configurar los pasos siguientes.'
    Terminar
}

$mcpPath = Join-Path $RepoPath '.mcp.json'
$mcpActual = $null
if (Test-Path -LiteralPath $mcpPath) {
    try { $mcpActual = Leer-Json $mcpPath } catch { Falla ".mcp.json no es JSON válido: $($_.Exception.Message)" }
}

function Arg-Server($Server, [string]$Indice) {
    # Devuelve el arg que sigue a $Indice (ej. '--bases'), o el primero si $Indice es vacío.
    if (-not $Server -or -not $Server.args) { return $null }
    $a = @($Server.args)
    if (-not $Indice) { return $a[0] }
    $i = [array]::IndexOf($a, $Indice)
    if ($i -ge 0 -and $i + 1 -lt $a.Count) { return $a[$i + 1] }
    return $null
}

# --- 4. mcpFirebird --------------------------------------------------------------------------

Escribir-Seccion 'Fork mcpFirebird'
if (-not $McpFirebirdPath -and $mcpActual) {
    $cliActual = Arg-Server $mcpActual.mcpServers.'firebird-desarrollo' ''
    if ($cliActual -and $cliActual -match 'dist[\\/]cli\.js$') { $McpFirebirdPath = Split-Path -Parent (Split-Path -Parent $cliActual) }
}
if (-not $McpFirebirdPath) { $McpFirebirdPath = Join-Path (Split-Path -Parent $RepoPath) 'mcpFirebird' }
$McpFirebirdPath = Normalizar-Ruta $McpFirebirdPath
$cli = Join-Path $McpFirebirdPath 'dist\cli.js'

if (En-UnidadVirtual $McpFirebirdPath) {
    Falla "$McpFirebirdPath está en la unidad virtual: npm install ahí corrompe los paquetes. Pasá -McpFirebirdPath en disco real."
} else {
    $sinDeps = -not (Test-Path -LiteralPath (Join-Path $McpFirebirdPath 'node_modules'))
    if (-not (Test-Path -LiteralPath (Join-Path $McpFirebirdPath '.git'))) {
        # Compilado del último GitHub Release (zip con dist/ y package.json): sin fuente ni build local.
        # Quien desarrolla el MCP clona el repo a mano en esta carpeta y cae en la rama de abajo.
        $pkgLocal = Join-Path $McpFirebirdPath 'package.json'
        $vLocal = if (Test-Path -LiteralPath $pkgLocal) { [version](Leer-Json $pkgLocal).version } else { $null }
        $ultimo = Probar-Nativo gh @('release', 'view', '-R', $McpFirebirdRepo, '--json', 'tagName', '--jq', '.tagName')
        if ($ultimo.Codigo -ne 0 -or -not $ultimo.Salida) {
            Aviso "mcpFirebird: no se pudo consultar el último release de $McpFirebirdRepo ($($ultimo.Salida))."
        } else {
            $tag = $ultimo.Salida
            $vUltimo = [version]$tag.TrimStart('v')
            if (-not $vLocal -or $vLocal -lt $vUltimo) {
                $desc = if ($vLocal) { "Actualizar mcpFirebird $vLocal -> $vUltimo" } else { "Instalar mcpFirebird $vUltimo" }
                $instalado = Aplicar "$desc desde el release $tag en $McpFirebirdPath (+ npm ci --omit=dev)" {
                    $tmp = Join-Path ([IO.Path]::GetTempPath()) "mcpFirebird-$([guid]::NewGuid().ToString('N'))"
                    try {
                        Invocar-Nativo gh @('release', 'download', $tag, '-R', $McpFirebirdRepo, '--pattern', '*.zip', '--dir', $tmp)
                        $zip = Get-ChildItem -LiteralPath $tmp -Filter '*.zip' | Select-Object -First 1
                        Expand-Archive -LiteralPath $zip.FullName -DestinationPath (Join-Path $tmp 'zip')
                        # dist\ se reemplaza entero: no quedan archivos que la versión nueva ya no trae.
                        $dist = Join-Path $McpFirebirdPath 'dist'
                        if (Test-Path -LiteralPath $dist) { Remove-Item -LiteralPath $dist -Recurse -Force }
                        New-Item -ItemType Directory -Force -Path $McpFirebirdPath | Out-Null
                        Copy-Item -Path (Join-Path $tmp 'zip\*') -Destination $McpFirebirdPath -Recurse -Force
                        Push-Location $McpFirebirdPath
                        try { Invocar-Nativo 'npm.cmd' @('ci', '--omit=dev') } finally { Pop-Location }
                    } finally {
                        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
                    }
                }
                if ($instalado) { $script:ReiniciarSesion = $true }
            } elseif ($sinDeps) {
                if (Aplicar "Instalar dependencias de mcpFirebird (npm ci --omit=dev en $McpFirebirdPath)" {
                        Push-Location $McpFirebirdPath
                        try { Invocar-Nativo 'npm.cmd' @('ci', '--omit=dev') } finally { Pop-Location }
                    }) { $script:ReiniciarSesion = $true }
            } else {
                Ok "mcpFirebird al día con el último release ($tag)"
            }
        }
    } else {
        # Clon con fuente: se actualiza y compila localmente.
        $traido = Sincronizar-Clon $McpFirebirdPath 'mcpFirebird'
        $sinBuild = -not (Test-Path -LiteralPath $cli) -or $sinDeps
        if ($traido -or $sinBuild) {
            $compilado = Aplicar "Compilar mcpFirebird (npm install + npm run build en $McpFirebirdPath)" {
                Push-Location $McpFirebirdPath
                try {
                    Invocar-Nativo 'npm.cmd' @('install')
                    Invocar-Nativo 'npm.cmd' @('run', 'build')
                } finally {
                    Pop-Location
                }
            }
            if ($compilado) { $script:ReiniciarSesion = $true }
        }
    }
    $pkgFork = Join-Path $McpFirebirdPath 'package.json'
    if (Test-Path -LiteralPath $pkgFork) {
        $vFork = [version](Leer-Json $pkgFork).version
        if ($vFork -lt $McpFirebirdMinimo) {
            Aviso "mcpFirebird $vFork es anterior a $McpFirebirdMinimo (el parámetro change y el login de sesión lo necesitan para las migraciones)."
        } else {
            Ok "mcpFirebird $vFork"
        }
    }
    if (Test-Path -LiteralPath $cli) { Ok "Compilado: $cli" } else { Aviso "Falta $cli (sin compilar)." }
}

# --- 5. .env ---------------------------------------------------------------------------------

Escribir-Seccion '.env'
$envPath = Join-Path $RepoPath '.env'
$envEjemplo = Join-Path $RepoPath '.env.example'
if (-not (Test-Path -LiteralPath $envPath)) {
    if (-not $Iniciales -and -not $SoloVerificar) {
        $Iniciales = Read-Host '  Iniciales del desarrollador para DEV_INITIALS (minúscula, sin puntos, ej. ap)'
    }
    if ($SoloVerificar) {
        Aplicar 'Crear .env desde .env.example con DEV_INITIALS' {} | Out-Null
    } elseif ($Iniciales -cnotmatch '^[a-z]+$') {
        Falla "DEV_INITIALS '$Iniciales' no es válido: solo letras minúsculas, sin puntos. Volvé a correr con -Iniciales."
    } else {
        Aplicar "Crear .env desde .env.example con DEV_INITIALS=$Iniciales y REPO_REAL_PATH=$RepoPath" {
            $lineas = Get-Content -LiteralPath $envEjemplo -Encoding UTF8 | ForEach-Object {
                if ($_ -match '^\s*DEV_INITIALS\s*=') { "DEV_INITIALS=$Iniciales" }
                elseif ($_ -match '^\s*REPO_REAL_PATH\s*=') { "REPO_REAL_PATH=$RepoPath" }
                else { $_ }
            }
            Escribir-Texto $envPath ($lineas -join "`r`n")
        } | Out-Null
    }
} else {
    $envActual = Leer-Env $envPath
    $ini = $envActual['DEV_INITIALS']
    if (-not $ini) { Aviso 'DEV_INITIALS está vacío en .env: los changes nuevos van a salir sin prefijo.' }
    elseif ($ini -cnotmatch '^[a-z]+$') { Aviso "DEV_INITIALS='$ini' en .env: debería ir en minúscula, sin puntos." }
    else { Ok "DEV_INITIALS=$ini" }

    # REPO_REAL_PATH: carpeta real del clon, para que los skills corran git -C aunque la sesión esté en Z:.
    $real = $envActual['REPO_REAL_PATH']
    if ($real -and -not (En-UnidadVirtual $real) -and ((Normalizar-Ruta $real) -ieq $RepoPath)) {
        Ok "REPO_REAL_PATH=$real"
    } else {
        if (-not $real) { $motivo = 'falta' }
        elseif (En-UnidadVirtual $real) { $motivo = "'$real' está en la unidad virtual" }
        else { $motivo = "'$real' no coincide con el clon" }
        Aplicar "Poner REPO_REAL_PATH=$RepoPath en .env ($motivo)" {
            Fijar-ClaveEnv $envPath 'REPO_REAL_PATH' $RepoPath
        } | Out-Null
    }

    if (Test-Path -LiteralPath $envEjemplo) {
        $envEj = Leer-Env $envEjemplo
        $nuevas = @($envEj.Keys | Where-Object { -not $envActual.Contains($_) -and $_ -ne 'REPO_REAL_PATH' })
        if ($nuevas.Count -gt 0) {
            Aplicar "Agregar a .env las claves nuevas de .env.example ($($nuevas -join ', ')), con el valor del ejemplo" {
                $lineas = @(Get-Content -LiteralPath $envPath -Encoding UTF8)
                foreach ($k in $nuevas) { $lineas += "$k=$($envEj[$k])" }
                Escribir-Texto $envPath ($lineas -join "`r`n")
            } | Out-Null
        }
    }
}

# --- 5a. Desarrollador en tickets-jkmate-mcp -------------------------------------------------

# El conector de claude.ai identifica al dueño de la cuenta de Claude, que puede ser compartida: los
# pedidos "a mí / mis tareas" usan JKMATE_COD_DESARROLLADOR (ver _shared/tickets-y-tareas.md).
# El script no puede consultar el MCP (es un conector de claude.ai): el código se pide a mano.
Escribir-Seccion 'Desarrollador en tickets-jkmate-mcp'
if (-not (Test-Path -LiteralPath $envPath)) {
    Aviso 'Sin .env no se puede revisar JKMATE_COD_DESARROLLADOR: volvé a correr el script después de crearlo.'
} else {
    $codDev = (Leer-Env $envPath)['JKMATE_COD_DESARROLLADOR']
    if ($codDev -match '^\d+$') {
        Ok "JKMATE_COD_DESARROLLADOR=$codDev"
    } else {
        if ($codDev) { Aviso "JKMATE_COD_DESARROLLADOR='$codDev' en .env no es numérico." }
        if (-not $CodDesarrollador -and -not $SoloVerificar) {
            $CodDesarrollador = (Read-Host ('  Tu COD_DESARROLLADOR en tickets-jkmate-mcp (ENTER para dejarlo para después; ' +
                    'si no lo sabés, pedile a Claude "listá los desarrolladores")')).Trim()
        }
        if ($SoloVerificar) {
            Aplicar 'Completar JKMATE_COD_DESARROLLADOR en .env' {} | Out-Null
        } elseif ($CodDesarrollador -match '^\d+$') {
            Aplicar "Poner JKMATE_COD_DESARROLLADOR=$CodDesarrollador en .env" {
                Fijar-ClaveEnv $envPath 'JKMATE_COD_DESARROLLADOR' $CodDesarrollador
            } | Out-Null
        } else {
            if ($CodDesarrollador) { Aviso "'$CodDesarrollador' no es un COD_DESARROLLADOR válido (solo dígitos)." }
            Aviso ('JKMATE_COD_DESARROLLADOR vacío: ante "creame una tarea a mí" o "mis tareas" el agente va a preguntar ' +
                'quién sos. Completalo en .env o volvé a correr con -CodDesarrollador.')
        }
    }
}

# --- 5b. Migraciones (jkmate-archive) --------------------------------------------------------

# jkmate-apply etiqueta cada DDL con su change (y con tu usuario, si hay login de sesión) y
# jkmate-archive sube la migración del change con ClienteFlutterMigraciones en modo consola.
# Nada de esto bloquea el resto del flujo: sin configuración, jkmate-archive archiva igual y avisa.
Escribir-Seccion 'Migraciones (jkmate-archive)'
if (-not (Test-Path -LiteralPath $envPath)) {
    Aviso 'Sin .env no se puede revisar la configuración de migraciones: volvé a correr el script después de crearlo.'
} else {
    $envMig = Leer-Env $envPath

    # Login de sesión de firebird-desarrollo: la variable de usuario con el mismo nombre gana sobre .env.
    $clavesLogin = @('FIREBIRD_LOGIN_COD_USUARIO_DB', 'FIREBIRD_LOGIN_CLAVE')
    $loginDefinido = @($clavesLogin | Where-Object { $envMig[$_] -or [Environment]::GetEnvironmentVariable($_, 'User') })
    if ($loginDefinido.Count -eq 2) {
        Ok 'Login de sesión de firebird-desarrollo configurado (los DDL quedan con tu usuario)'
    } elseif ($loginDefinido.Count -eq 1) {
        $falta = @($clavesLogin | Where-Object { $loginDefinido -notcontains $_ })[0]
        Falla "Falta $falta en .env: con solo una de las dos claves de login, toda consulta de firebird-desarrollo falla."
    } else {
        Aviso ('Sin login de sesión: los DDL que aplica el agente quedan como ANONIMO en DB_AUDITORIA_CAMBIOS. ' +
            'Pedí el alta en DB_USUARIOS de DESARROLLO y completá FIREBIRD_LOGIN_COD_USUARIO_DB y FIREBIRD_LOGIN_CLAVE en .env (README, Setup inicial).')
    }

    # ClienteFlutterMigraciones: si la clave está vacía y la app está en la ruta por defecto, se ofrece completarla.
    $exeCfm = $envMig['CF_MIGRACIONES_EXE']
    if (-not $exeCfm -and (Test-Path -LiteralPath $CfmRutaDefecto)) {
        if (Aplicar "Poner CF_MIGRACIONES_EXE=$CfmRutaDefecto en .env (instalación encontrada)" {
                Fijar-ClaveEnv $envPath 'CF_MIGRACIONES_EXE' $CfmRutaDefecto
            }) { $exeCfm = $CfmRutaDefecto }
    }
    if (-not $exeCfm) {
        Aviso ("CF_MIGRACIONES_EXE vacío y ClienteFlutterMigraciones no está en $CfmRutaDefecto`: jkmate-archive archiva igual " +
            "pero no sube la migración. Instalá la app ($CfmMinimo o superior) y completá CF_MIGRACIONES_EXE.")
    } elseif (-not (Test-Path -LiteralPath $exeCfm)) {
        Aviso "CF_MIGRACIONES_EXE apunta a '$exeCfm', que no existe."
    } else {
        $vTexto = (Get-Item -LiteralPath $exeCfm).VersionInfo.ProductVersion
        $vCfm = $null
        if ($vTexto -match '^(\d+\.\d+\.\d+)') { $vCfm = [version]$Matches[1] }
        if (-not $vCfm) {
            Aviso "No pude leer la versión de $exeCfm`: se necesita $CfmMinimo o superior (modos consola --subir y --pendientes)."
        } elseif ($vCfm -lt $CfmMinimo) {
            Aviso "ClienteFlutterMigraciones $vCfm es anterior a $CfmMinimo`: sin --pendientes los skills no avisan de migraciones sin aplicar (y antes de 1.2.0, jkmate-archive no puede subir la migración)."
        } else {
            Ok "ClienteFlutterMigraciones $vTexto ($exeCfm)"
            $script:CfmConfigurado = $true
        }
    }
    $conexionCfm = $envMig['CF_MIGRACIONES_CONEXION']
    if ($conexionCfm) {
        Ok "CF_MIGRACIONES_CONEXION=$conexionCfm"
    } elseif ($exeCfm) {
        Aviso 'CF_MIGRACIONES_CONEXION vacío: completalo con el nombre de la conexión Cliente que apunta a DESARROLLO en ClienteFlutterMigraciones.'
    }
}

# --- 5c. VS Code: git.ignoredRepositories ----------------------------------------------------

# Solo necesario con ADA < 1.5.1 (con 1.5.1 .git no se ve en Z:); se aplica igual porque no hace daño.
# El panel de git de VS Code corre git status en background; con un ADA anterior y una ventana abierta
# sobre la unidad virtual, escribía .git/index a través de WinFsp. Va en los settings de USUARIO: .vscode\settings.json
# del repo es el mismo archivo visto desde Z: y desde el clon, y apagaría git en los dos.
Escribir-Seccion 'VS Code: git.ignoredRepositories'
$vsDir = Join-Path $env:APPDATA 'Code\User'
$vsSettings = Join-Path $vsDir 'settings.json'
if (-not $script:Montaje) {
    Aviso 'appsettings.json de ADA no tiene MountPoint: no se puede armar la ruta del repo en la unidad virtual.'
} elseif (-not (Test-Path -LiteralPath $vsDir)) {
    Aviso "No existe $vsDir (VS Code no instalado o sin abrir nunca): configurá git.ignoredRepositories a mano, ver README."
} else {
    $rutaZ = "$($script:Montaje)\$Instancia"
    $rutaZJson = $rutaZ.Replace('\', '\\')
    $texto = ''
    if (Test-Path -LiteralPath $vsSettings) { $texto = [IO.File]::ReadAllText($vsSettings) }
    # Texto, no ConvertFrom-Json: settings.json de VS Code es JSONC (comentarios, comas finales).
    $reClave = [regex]'"git\.ignoredRepositories"\s*:\s*\[([^\]]*)\]'
    $m = $reClave.Match($texto)
    $actuales = @()
    if ($m.Success) {
        $actuales = @([regex]::Matches($m.Groups[1].Value, '"((?:[^"\\]|\\.)*)"') | ForEach-Object { $_.Groups[1].Value.Replace('\\', '\') })
    }
    if ($actuales | Where-Object { $_.TrimEnd('\') -ieq $rutaZ }) {
        Ok "git.ignoredRepositories incluye $rutaZ"
    } else {
        $agregado = Aplicar "Agregar $rutaZ a git.ignoredRepositories en $vsSettings (respaldo en settings.json.bak)" {
            if ($texto) { [IO.File]::WriteAllText("$vsSettings.bak", $texto, (New-Object System.Text.UTF8Encoding($false))) }
            if ($m.Success) {
                $interior = $m.Groups[1].Value
                $sep = ''
                if ($interior.Trim()) { $sep = ', ' }
                $nuevo = $texto.Substring(0, $m.Index) + "`"git.ignoredRepositories`": [`"$rutaZJson`"$sep$($interior.TrimStart())]" + $texto.Substring($m.Index + $m.Length)
            } elseif ($texto -match '^\s*\{') {
                $i = $texto.IndexOf('{')
                $resto = $texto.Substring($i + 1)
                $coma = ','
                if ($resto -match '^\s*\}') { $coma = '' }
                $nuevo = $texto.Substring(0, $i + 1) + "`r`n    `"git.ignoredRepositories`": [`"$rutaZJson`"]$coma" + $resto
            } else {
                if ($texto.Trim()) { throw "$vsSettings no empieza con '{': editalo a mano." }
                $nuevo = "{`r`n    `"git.ignoredRepositories`": [`"$rutaZJson`"]`r`n}"
            }
            Escribir-Texto $vsSettings $nuevo
        }
        if ($agregado) { $script:ReiniciarSesion = $true }
    }
}

# --- 6. Registro de bases de clientes --------------------------------------------------------

Escribir-Seccion 'Registro de bases de clientes'
if (-not $RegistroBases -and $mcpActual) { $RegistroBases = Arg-Server $mcpActual.mcpServers.'firebird-clientes' '--bases' }
if (-not $RegistroBases) { $RegistroBases = Join-Path $env:USERPROFILE '.jkmate\bases-firebird.json' }
$RegistroBases = Normalizar-Ruta $RegistroBases
$passwordEnvs = @()

if (-not (Test-Path -LiteralPath $RegistroBases)) {
    # Se crea vacío, solo con defaults: las bases de clientes se agregan a mano después.
    Aplicar "Crear el registro $RegistroBases vacío, solo con la sección defaults (se piden host, port, user y charset)" {
        Write-Host '  Valores por defecto de las bases de clientes (ENTER toma el valor entre corchetes):'
        $defaults = [ordered]@{}
        foreach ($campo in @(
                @{ Nombre = 'host'; Valor = '127.0.0.1' },
                @{ Nombre = 'port'; Valor = '3050' },
                @{ Nombre = 'user'; Valor = 'SYSDBA' },
                @{ Nombre = 'charset'; Valor = 'ISO8859_1' })) {
            $r = (Read-Host "    $($campo.Nombre) [$($campo.Valor)]").Trim()
            if (-not $r) { $r = $campo.Valor }
            $defaults[$campo.Nombre] = $r
        }
        $puerto = 0
        if (-not [int]::TryParse($defaults['port'], [ref]$puerto) -or $puerto -le 0) { throw "port '$($defaults['port'])' no es un número válido" }
        $defaults['port'] = $puerto
        $script:registro = [pscustomobject]@{ defaults = [pscustomobject]$defaults; bases = [pscustomobject]@{} }
        Escribir-Json $RegistroBases $script:registro
        Write-Host '  Agregá las bases de clientes en "bases" (formato en mcpFirebird/examples/bases-firebird.example.json), sin passwords.'
    } | Out-Null
} else {
    try {
        $registro = Leer-Json $RegistroBases
        $aliasBases = @($registro.bases.PSObject.Properties | ForEach-Object { $_.Name })
        Ok "$RegistroBases ($($aliasBases.Count) base(s): $($aliasBases -join ', '))"
        foreach ($p in $registro.bases.PSObject.Properties) {
            if ($p.Value.passwordEnv) { $passwordEnvs += $p.Value.passwordEnv }
            if ($p.Value.database -ieq $inst.DbDatabase) {
                Aviso "La base '$($p.Name)' del registro es la de desarrollo: DESARROLLO se usa siempre por firebird-desarrollo, conviene sacarla."
            }
            if ($p.Value.password) { Aviso "La base '$($p.Name)' tiene password en el registro: pasala a una variable de entorno (passwordEnv)." }
        }
    } catch {
        Falla "$RegistroBases no es JSON válido: $($_.Exception.Message)"
    }
}

# Hardlink en .config-local\ para verlo desde el explorador del repo.
$link = Join-Path $RepoPath '.config-local\bases-firebird.json'
if (Test-Path -LiteralPath $RegistroBases) {
    if ((Split-Path -Qualifier $link) -ine (Split-Path -Qualifier $RegistroBases)) {
        Ok "El registro está en otro disco que el repo: no se puede hacer hardlink en .config-local\ (opcional)."
    } elseif (-not (Test-Path -LiteralPath $link)) {
        Aplicar "Crear hardlink $link -> $RegistroBases" {
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $link) | Out-Null
            New-Item -ItemType HardLink -Path $link -Target $RegistroBases | Out-Null
        } | Out-Null
    } else {
        $nombres = (Probar-Nativo fsutil @('hardlink', 'list', $link)).Salida -split "`r?`n"
        $sinUnidad = $RegistroBases.Substring(2)
        if ($nombres -icontains $sinUnidad) {
            Ok 'Hardlink en .config-local\ vigente'
        } elseif ((Get-FileHash -LiteralPath $link).Hash -eq (Get-FileHash -LiteralPath $RegistroBases).Hash) {
            Aplicar "El hardlink $link se cortó (copia idéntica): reemplazarlo por un hardlink nuevo" {
                Remove-Item -LiteralPath $link -Force
                New-Item -ItemType HardLink -Path $link -Target $RegistroBases | Out-Null
            } | Out-Null
        } else {
            Aviso "$link ya no es hardlink de $RegistroBases y su contenido difiere. Vale el de --bases ($RegistroBases): pasá lo que falte, borrá $link y volvé a correr el script."
        }
    }
}

# --- 7. .mcp.json ----------------------------------------------------------------------------

Escribir-Seccion '.mcp.json'
$deseados = [ordered]@{}
$deseados["jk3-$Instancia"] = [ordered]@{ command = $adaExe; args = @('--mcp', "--instance=$Instancia") }
$deseados['firebird-desarrollo'] = [ordered]@{
    command = 'node'
    args    = @($cli, '--host', "$($inst.DbHost)", '--port', "$($inst.DbPort)", '--database', "$($inst.DbDatabase)",
                '--user', "$($inst.DbUser)", '--charset', "$($inst.DbCharset)")
    env     = [ordered]@{ ALLOW_RAW_SQL = 'true' }
}
$deseados['firebird-clientes'] = [ordered]@{ command = 'node'; args = @($cli, '--bases', $RegistroBases) }

if (-not $mcpActual) {
    if (-not (Test-Path -LiteralPath $mcpPath)) {
        if (Aplicar "Crear .mcp.json con jk3-$Instancia, firebird-desarrollo y firebird-clientes" {
            Escribir-Json $mcpPath ([ordered]@{ mcpServers = $deseados })
        }) { $script:ReiniciarSesion = $true }
    }
} else {
    $servers = [ordered]@{}
    foreach ($p in $mcpActual.mcpServers.PSObject.Properties) { $servers[$p.Name] = $p.Value }

    if ($servers.Contains('firebird-desarrollo')) {
        $envFd = $servers['firebird-desarrollo'].env
        if (-not ($envFd -and $envFd.ALLOW_RAW_SQL)) {
            $deseados['firebird-desarrollo'].Remove('env')
            Ok 'firebird-desarrollo sin ALLOW_RAW_SQL: escritura deshabilitada a propósito, se respeta.'
        }
        if ($envFd -and (@($envFd.PSObject.Properties.Name) -match 'PASS')) {
            Aviso 'firebird-desarrollo tiene una password en env de .mcp.json: sacala y usá la variable de usuario FIREBIRD_PASSWORD.'
        }
    }

    $aCambiar = @()
    foreach ($n in $deseados.Keys) {
        if (-not $servers.Contains($n)) {
            Aviso "Falta el server $n en .mcp.json."
            $aCambiar += $n
            continue
        }
        $actual = $servers[$n] | ConvertTo-Json -Depth 20 -Compress
        $esperado = $deseados[$n] | ConvertTo-Json -Depth 20 -Compress
        if ($actual -ieq $esperado) {
            Ok "$n coincide con appsettings.json y las rutas locales"
        } else {
            Write-Host "  [difiere] $n" -ForegroundColor Yellow
            Write-Host "    actual:   $actual"
            Write-Host "    esperado: $esperado"
            $aCambiar += $n
        }
    }
    foreach ($n in $servers.Keys) {
        if ($deseados.Contains($n)) { continue }
        if ($n -match '^firebird') {
            Aviso "Server viejo '$n' en .mcp.json: migrarlo a firebird-desarrollo/firebird-clientes (README, sección MCP servers) y sacarlo."
        } elseif ($n -match '^jk3-') {
            Aviso "'$n' es de otra instancia: cada checkout declara un único server jk3-*."
        }
    }
    if ($aCambiar.Count -gt 0) {
        if (Aplicar "Actualizar en .mcp.json: $($aCambiar -join ', ') (el resto de los servers queda igual)" {
            foreach ($n in $aCambiar) { $servers[$n] = $deseados[$n] }
            Escribir-Json $mcpPath ([ordered]@{ mcpServers = $servers })
        }) { $script:ReiniciarSesion = $true }
    }
}

# --- 8. .claude\settings.local.json ----------------------------------------------------------

Escribir-Seccion '.claude\settings.local.json'
$slPath = Join-Path $RepoPath '.claude\settings.local.json'
$requeridos = @("jk3-$Instancia", 'firebird-desarrollo', 'firebird-clientes')
if (-not (Test-Path -LiteralPath $slPath)) {
    if (Aplicar "Crear .claude\settings.local.json habilitando $($requeridos -join ', ')" {
        $slEjemplo = Join-Path $RepoPath '.claude\settings.local.json.example'
        $sl = [pscustomobject]@{}
        if (Test-Path -LiteralPath $slEjemplo) { $sl = Leer-Json $slEjemplo }
        $sl | Add-Member -NotePropertyName enabledMcpjsonServers -NotePropertyValue $requeridos -Force
        Escribir-Json $slPath $sl
    }) { $script:ReiniciarSesion = $true }
} else {
    $sl = Leer-Json $slPath
    $habilitados = @($sl.enabledMcpjsonServers | Where-Object { $_ })
    $faltan = @($requeridos | Where-Object { $habilitados -notcontains $_ })
    if ($faltan.Count -eq 0) {
        Ok "enabledMcpjsonServers incluye $($requeridos -join ', ')"
    } elseif (Aplicar "Agregar a enabledMcpjsonServers: $($faltan -join ', ')" {
        $sl | Add-Member -NotePropertyName enabledMcpjsonServers -NotePropertyValue ($habilitados + $faltan) -Force
        Escribir-Json $slPath $sl
    }) { $script:ReiniciarSesion = $true }
}
# Permiso sin pregunta solo para las consultas al VCS (solo lectura): búsqueda de formularios y, desde
# ADA 1.11.0, búsqueda y listado de tomados de métodos de webservice y browsers. Solicitar, tomar,
# enviar y liberar siguen pidiendo permiso: el nombre del server depende de la instancia, por eso va
# acá y no en .claude\settings.json.
$permisosVcs = @(
    "mcp__jk3-${Instancia}__buscar_formulario_vcs",
    "mcp__jk3-${Instancia}__buscar_metodos_webservice_disponibles_vcs",
    "mcp__jk3-${Instancia}__buscar_browsers_disponibles_vcs",
    "mcp__jk3-${Instancia}__listar_metodos_webservice_tomados_vcs",
    "mcp__jk3-${Instancia}__listar_browsers_tomados_vcs"
)
if (Test-Path -LiteralPath $slPath) {
    $sl = Leer-Json $slPath
    $allow = @()
    if ($sl.PSObject.Properties['permissions'] -and $sl.permissions.PSObject.Properties['allow']) {
        $allow = @($sl.permissions.allow | Where-Object { $_ })
    }
    $faltanPermisos = @($permisosVcs | Where-Object { $allow -notcontains $_ })
    if ($faltanPermisos.Count -eq 0) {
        Ok "permissions.allow incluye $($permisosVcs -join ', ')"
    } elseif (Aplicar "Agregar a permissions.allow: $($faltanPermisos -join ', ') (el resto de las reglas queda igual)" {
        if (-not $sl.PSObject.Properties['permissions']) {
            $sl | Add-Member -NotePropertyName permissions -NotePropertyValue ([pscustomobject]@{}) -Force
        }
        $sl.permissions | Add-Member -NotePropertyName allow -NotePropertyValue ($allow + $faltanPermisos) -Force
        Escribir-Json $slPath $sl
    }) { $script:ReiniciarSesion = $true }
} elseif ($SoloVerificar) {
    Write-Host "  [pendiente] Agregar a permissions.allow: $($permisosVcs -join ', ')" -ForegroundColor DarkYellow
    $script:Pendientes.Add("Agregar a permissions.allow: $($permisosVcs -join ', ')")
}
# Código Delphi (opcional, tools/delphi-sync/README.md): DELPHI_SRC_PATH como directorio de trabajo
# del agente, para que lea y busque ahí sin pedir permiso por archivo. Es local: cada uno tiene su ruta.
$delphiSrc = $null
if (Test-Path -LiteralPath $envPath) { $delphiSrc = (Leer-Env $envPath)['DELPHI_SRC_PATH'] }
if (-not $delphiSrc) {
    Ok 'Código Delphi no configurado (DELPHI_SRC_PATH vacío en .env): additionalDirectories queda igual'
} elseif (-not (Test-Path -LiteralPath $delphiSrc -PathType Container)) {
    Aviso "DELPHI_SRC_PATH='$delphiSrc' no existe todavía: corré tools\delphi-sync\sync-delphi.ps1 y volvé a correr este script."
} elseif (En-UnidadVirtual $delphiSrc) {
    Aviso "DELPHI_SRC_PATH='$delphiSrc' cae en la unidad virtual de ADA: elegí una carpeta física fuera de $($script:Montaje)."
} elseif (Test-Path -LiteralPath $slPath) {
    $delphiSrc = Normalizar-Ruta $delphiSrc
    $sl = Leer-Json $slPath
    $dirs = @()
    if ($sl.PSObject.Properties['permissions'] -and $sl.permissions.PSObject.Properties['additionalDirectories']) {
        $dirs = @($sl.permissions.additionalDirectories | Where-Object { $_ })
    }
    $ya = @($dirs | Where-Object { (Normalizar-Ruta "$_") -ieq $delphiSrc })
    if ($ya.Count -gt 0) {
        Ok "permissions.additionalDirectories incluye $delphiSrc"
    } elseif (Aplicar "Agregar $delphiSrc (DELPHI_SRC_PATH) a permissions.additionalDirectories (el resto queda igual)" {
        if (-not $sl.PSObject.Properties['permissions']) {
            $sl | Add-Member -NotePropertyName permissions -NotePropertyValue ([pscustomobject]@{}) -Force
        }
        $sl.permissions | Add-Member -NotePropertyName additionalDirectories -NotePropertyValue ($dirs + $delphiSrc) -Force
        Escribir-Json $slPath $sl
    }) { $script:ReiniciarSesion = $true }
} elseif ($SoloVerificar) {
    Write-Host "  [pendiente] Agregar $delphiSrc a permissions.additionalDirectories" -ForegroundColor DarkYellow
    $script:Pendientes.Add("Agregar $delphiSrc a permissions.additionalDirectories")
}

# --- 9. Passwords ----------------------------------------------------------------------------

Escribir-Seccion 'Passwords (variables de entorno del usuario)'
foreach ($v in (@('FIREBIRD_PASSWORD') + $passwordEnvs | Select-Object -Unique)) {
    $valor = [Environment]::GetEnvironmentVariable($v, 'User')
    if (-not $valor) { $valor = [Environment]::GetEnvironmentVariable($v, 'Machine') }
    if ($valor) { Ok "$v definida"; continue }
    if (Aplicar "Definir la variable de usuario $v (la password se pide oculta y no se guarda en ningún archivo)" {
        $seguro = Read-Host -AsSecureString "  Password para $v"
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($seguro)
        try { $plano = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
        if (-not $plano) { throw 'password vacía' }
        [Environment]::SetEnvironmentVariable($v, $plano, 'User')
    }) { $script:ReiniciarSesion = $true }
}

# --- 10. Plugin de Claude Code ---------------------------------------------------------------

Escribir-Seccion "Plugin $Plugin"
if ($SinPlugin) {
    Ok 'Salteado (-SinPlugin)'
} elseif (-not $hayClaude) {
    Aviso "Sin CLI claude: instalá el plugin desde Claude Code con /plugin install $Plugin"
} else {
    $mercados = (Probar-Nativo claude @('plugin', 'marketplace', 'list')).Salida
    if ($mercados -notmatch [regex]::Escape($Marketplace)) {
        Aplicar "Agregar el marketplace $MarketplaceRepo" { Invocar-Nativo claude @('plugin', 'marketplace', 'add', $MarketplaceRepo) } | Out-Null
    } elseif ($Modo -eq 'Actualizar') {
        Aplicar "Actualizar el marketplace $Marketplace" { Invocar-Nativo claude @('plugin', 'marketplace', 'update', $Marketplace) } | Out-Null
    } else {
        Ok "Marketplace $Marketplace configurado"
    }
    $instalados = (Probar-Nativo claude @('plugin', 'list')).Salida
    if ($instalados -notmatch [regex]::Escape($Plugin)) {
        if (Aplicar "Instalar el plugin $Plugin (scope user)" { Invocar-Nativo claude @('plugin', 'install', $Plugin, '--scope', 'user') }) {
            $script:ReiniciarSesion = $true
        }
    } elseif ($Modo -eq 'Actualizar') {
        if (Aplicar "Actualizar el plugin $Plugin" { Invocar-Nativo claude @('plugin', 'update', $Plugin) }) {
            $script:ReiniciarSesion = $true
        }
    } else {
        Ok "Plugin $Plugin instalado"
    }
}

# --- 11. Playwright (opcional) ---------------------------------------------------------------

if ($ConPlaywright) {
    Escribir-Seccion 'Playwright (E2E)'
    $pkg = Leer-Json (Join-Path $RepoPath 'package.json')
    $vPw = $pkg.devDependencies.'@playwright/test'
    $pwPkg = Join-Path $RepoPath 'node_modules\@playwright\test\package.json'
    $vInstalada = $null
    if (Test-Path -LiteralPath $pwPkg) { $vInstalada = (Leer-Json $pwPkg).version }
    if ($vInstalada -eq $vPw) {
        Ok "@playwright/test $vInstalada instalado en el repo"
    } else {
        # npm install contra la carpeta real; nunca a través de la unidad virtual.
        Aplicar "npm install en $RepoPath (@playwright/test $vPw)" {
            Push-Location $RepoPath
            try { Invocar-Nativo 'npm.cmd' @('install') } finally { Pop-Location }
        } | Out-Null
    }
    $cachePw = Join-Path $env:LOCALAPPDATA 'ms-playwright'
    $hayChromium = (Test-Path -LiteralPath $cachePw) -and (Get-ChildItem -LiteralPath $cachePw -Directory -Filter 'chromium-*' | Select-Object -First 1)
    $cliPw = Join-Path $RepoPath 'node_modules\@playwright\test\cli.js'
    if ($hayChromium) {
        Ok "Chromium descargado en $cachePw"
    } elseif (Test-Path -LiteralPath $cliPw) {
        Aplicar 'Descargar Chromium para Playwright (solo Chromium, caché del usuario)' {
            Invocar-Nativo node @($cliPw, 'install', 'chromium')
        } | Out-Null
    } else {
        Aviso 'Sin @playwright/test instalado no se puede descargar Chromium.'
    }
    $pwLocal = Join-Path $RepoPath "playwright\local\$Instancia.json"
    if (Test-Path -LiteralPath $pwLocal) {
        Ok "playwright\local\$Instancia.json presente"
    } else {
        Aviso "Falta playwright\local\$Instancia.json (host y credenciales): crealo a mano, ver docs/testing/playwright-config.md."
    }
}

# --- 12. Conectividad ------------------------------------------------------------------------

Escribir-Seccion 'Conectividad con Firebird'
$destinos = [ordered]@{}
$destinos["$($inst.DbHost):$($inst.DbPort)"] = "desarrollo ($Instancia)"
if ($registro -and $registro.bases) {
    $hostDef = '127.0.0.1'
    $puertoDef = 3050
    if ($registro.defaults) {
        if ($registro.defaults.host) { $hostDef = $registro.defaults.host }
        if ($registro.defaults.port) { $puertoDef = $registro.defaults.port }
    }
    foreach ($p in $registro.bases.PSObject.Properties) {
        $h = $hostDef
        $pt = $puertoDef
        if ($p.Value.host) { $h = $p.Value.host }
        if ($p.Value.port) { $pt = $p.Value.port }
        $clave = "${h}:$pt"
        if ($destinos.Contains($clave)) { $destinos[$clave] += ", $($p.Name)" } else { $destinos[$clave] = $p.Name }
    }
}
foreach ($d in $destinos.Keys) {
    $partes = $d -split ':'
    if (Probar-Puerto $partes[0] ([int]$partes[1])) { Ok "$d responde ($($destinos[$d]))" }
    else { Aviso "$d no responde ($($destinos[$d])): servidor apagado, firewall o VPN." }
}

Terminar
