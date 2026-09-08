# Jk3OpenSpec

Workspace de desarrollo **JakeMate/JK3**: la plataforma Low-Code expone su base de datos como un
VFS (Virtual File System) vía un servidor MCP propio (`jk3-DESARROLLO` en [.mcp.json](.mcp.json)).
No es un repo de código tradicional — no hay build/lint/test como tal, y la fuente de verdad de
cada formulario es la base de datos, no los archivos que se ven en disco.

Ver [CLAUDE.md](CLAUDE.md) para la guía completa de cómo trabajar en este repo (capas de
planificación vs. implementación, reglas de MCP, seguridad de datos, etc.).

## Estructura

```
openspec/            # planificación spec-driven (OpenSpec): changes/, specs/
JK3-ADA/Forms/        # formularios Low-Code montados, uno por checkout de desarrollador
db-scripts/           # scripts SQL pendientes/aplicados (ver db-scripts/README.md)
docs/                 # documentación (notas de tickets, guías, resúmenes)
playwright/           # suite de testing E2E (ver docs/testing/)
workspace/            # insumos temporales del ciclo SDD, sin versionar (ver workspace/README.md)
```

## Flujo de trabajo (skills `jkmate-*`)

La planificación de un change se maneja siempre con las skills `jkmate-*` (`.claude/skills/`), nunca
invocando los comandos `openspec-*` del plugin pelados — cada `jkmate-*` es una capa fina que agrega
reglas específicas de este repo (trazabilidad con tarea/ticket, protocolo de compilación JK3, flujo
seguro de `db-scripts/`, etc.) antes/después de delegar en el flujo real de OpenSpec.

Flujo normal de un desarrollador sobre un change ya propuesto:

```
jkmate-propose -> jkmate-apply -> jkmate-archive
                (jkmate-update, si hace falta ajustar el alcance
                 antes de aplicar o antes de archivar)
```

- **`jkmate-propose`**: genera los artifacts (`proposal.md`, specs, `design.md`, `tasks.md`) a partir
  de un número de tarea de desarrollador, un ticket de soporte, o una descripción libre.
- **`jkmate-apply`**: implementa las tasks del change.
- **`jkmate-archive`**: sincroniza specs y archiva el change una vez implementado.
- **`jkmate-update`**: revisa/ajusta un change ya existente — se intercala antes de `apply` o antes de
  `archive` solo cuando cambia algo del alcance ya propuesto, no es un paso fijo del flujo.

`jkmate-explore` (modo de pensar, sin implementar) es el punto de entrada típico de un **rol
analista** para investigar un problema o ticket antes de comprometerse a un change — no forma parte
del flujo de desarrollo de arriba. Un desarrollador puede llegar a usarlo también, pero es poco
frecuente.

## Flujo Git (repo físico, fuera del VFS)

Los comandos de git/GitHub **no funcionan sobre la unidad virtual** (`Z:\DESARROLLO`, montada por
WinFsp) — hay que ejecutarlos en la carpeta física donde cada desarrollador tenga clonado
[jk3-low-code](https://github.com/JKmate-Software/jk3-low-code) en disco real. Esa carpeta física
apunta al mismo repo que se ve montado en el VFS, pero el `.git` real y los comandos de git solo
operan bien fuera de la unidad virtual.

Esta es una limitación conocida del VFS
([ada-vfs#4](https://github.com/JKmate-Software/ada-vfs/issues/4)), y el flujo de abajo (clon físico
+ trabajar el ciclo SDD sobre el VFS + commit/push desde el clon físico) es el mecanismo **oficial**
para trabajar con git/GitHub en este repo — no un workaround provisorio a discontinuar si el issue
se resuelve.

Setup inicial (una sola vez por máquina, si todavía no tenés el clon físico):

```
gh repo clone JKmate-Software/jk3-low-code
```

Ciclo de trabajo por change:

```
1. En la carpeta física del clon: git pull
2. Trabajar el ciclo SDD sobre el VFS (Z:\DESARROLLO):
   jkmate-propose -> jkmate-apply -> jkmate-archive
3. De vuelta en la carpeta física del clon: commit y push
```

Comandos de los pasos 1 y 3 (en la carpeta física, nunca en `Z:\DESARROLLO`):

```
git pull

git add -A
git commit -m "mensaje del commit"
git push
```

## Setup

### Plugins de Claude Code

Este repo tiene habilitado el plugin `convenciones-jkmate` del marketplace
[Jk3PluginClaude](https://github.com/JKmate-Software/Jk3-plugin-claude) (ver
`.claude/settings.json`, clave `extraKnownMarketplaces` + `enabledPlugins`). El marketplace se
agrega solo, pero cada desarrollador tiene que instalar el plugin una vez en su sesión de Claude
Code:

```
/plugin install convenciones-jkmate@Jk3PluginClaude
```

Ver el [README de Jk3PluginClaude](https://github.com/JKmate-Software/Jk3-plugin-claude) para más
detalle sobre qué trae el plugin.

**Actualizar el plugin** cuando el marketplace tiene skills nuevas o cambiadas:

```
/plugin install convenciones-jkmate@Jk3PluginClaude
```

Al usar la notación `<plugin>@<marketplace>`, este comando refresca primero el marketplace
(`Jk3PluginClaude`) y reinstala el plugin con la última versión. Si hace falta refrescar el listado
de marketplaces sin reinstalar nada, `/plugin marketplace update Jk3PluginClaude` (o sin argumento,
para refrescar todos). El auto-update está deshabilitado por defecto para marketplaces custom como
este (se puede activar con `/plugin` → Marketplaces, o `"autoUpdate": true` en
`extraKnownMarketplaces` de `.claude/settings.json`). Los cambios aplican en la próxima sesión, o de
inmediato con `/reload-plugins`.

### Iniciales del desarrollador (`.env`)

`jkmate-propose` prefija el nombre de cada change nuevo con tus iniciales (ej. `ap-nombre-del-change`)
si encuentra la variable `DEV_INITIALS` en un `.env` en la raíz del repo. Setup una sola vez:

```
cp .env.example .env
```

Y completar `DEV_INITIALS` con tus iniciales en minúscula, sin puntos (ej. `ap`). `.env` está
gitignoreado — es config local por desarrollador, no se versiona. Si no existe el archivo o la
variable está vacía, `jkmate-propose` sigue funcionando igual, sin prefijo.

### Testing (Playwright)

El toolchain (Node + `@playwright/test` + Chromium) se instala una sola vez por máquina fuera del
repo — **nunca correr `npm install` dentro de `playwright/`** (el disco está montado por WinFsp y
corrompe los paquetes). Ver `docs/testing/instalador-playwright.md`.

**Configurar `playwright/local/`** (gitignoreado, config local por desarrollador — host/puerto y
credenciales de cada instancia montada, no son fijos entre máquinas): crear un archivo
`playwright/local/<Instancia>.json` (ej. `DESARROLLO.json` para la instancia `DESARROLLO/`) con:

```json
{
  "baseUrl": "http://localhost:7000",
  "credenciales": {
    "default": { "usuario": "apelaez", "clave": "1" },
    "porFormulario": {
      "100841265-ver_movimientos_fondos": { "usuario": "apelaez", "clave": "1" }
    }
  }
}
```

`baseUrl` es el host:puerto de esa instancia (lo sabe el developer, es quien la montó);
`credenciales.default` se usa salvo que el formulario tenga un override en `porFormulario` (clave =
nombre de carpeta del formulario en `Forms/`, con el prefijo numérico incluido). Un archivo por
instancia si tenés más de una montada. Detalle completo en `docs/testing/playwright-config.md`.

## MCP servers

### `jk3-<Instancia>`

VFS/API de la plataforma Low-Code (formularios, browsers, reportes, webservices) más acceso
directo a Firebird. Cada entrada de [.mcp.json](.mcp.json) arranca un proceso
`ADA-JK3-FS.exe --mcp --instance=<Alias>` — requiere tener `ADA-JK3-FS.exe` instalado localmente
(por defecto `C:\jakemate\ADA_VFS\ADA-JK3-FS.exe`) y ese `<Alias>` dado de alta en el
`JK3Instances` del `appsettings.json` de ADA (por defecto
`C:\jakemate\ADA_VFS\appsettings.json`), con los datos de conexión a Firebird y las credenciales
JK3 de esa instancia.

Para agregar o habilitar una instancia:

1. Confirmar que existe una entrada con ese `Alias` en `JK3Instances` de `appsettings.json` (si no
   existe, agregarla ahí primero — es config de ADA, no de este repo).
2. Declarar el server en `.mcp.json` (commiteado, compartido por todos los desarrolladores):
   ```json
   "jk3-<Alias>": {
     "command": "C:\\jakemate\\ADA_VFS\\ADA-JK3-FS.exe",
     "args": ["--mcp", "--instance=<Alias>"]
   }
   ```
3. Habilitarlo en `.claude/settings.local.json` (gitignoreado, local a tu checkout): agregar
   `"jk3-<Alias>"` al array `enabledMcpjsonServers`.
4. Reiniciar la sesión de Claude Code para que cargue el server nuevo.

Si este repo está montado en más de una ruta hermana bajo el mismo VFS de ADA (p.ej. `Z:\LOCAL` y
`Z:\DESARROLLO`, una por instancia), esas rutas son el mismo checkout físico — `.mcp.json` y
`.claude/settings.local.json` incluidos — así que ahí es intencional declarar y habilitar todos
los `jk3-*` a la vez. Ver "Múltiples checkouts hermanos" en [CLAUDE.md](CLAUDE.md) para cómo se
resuelve, vía `MCP_INSTANCE_MAP` en `.env`, cuál server le corresponde a cada sesión.

### `mcp-tickets-jakemate`

Tickets de soporte JKmate, usado por la skill `jkmate-explore`. No se configura en este repo —
depende del setup global de Claude Code de cada desarrollador (`claude mcp` o `/mcp` en una
sesión interactiva).
