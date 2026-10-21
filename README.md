# Jk3OpenSpec

Workspace de desarrollo **JakeMate/JK3**. La plataforma Low-Code expone su base de datos como un
VFS (Virtual File System) vía un servidor MCP propio (`jk3-<Instancia>`, ver [.mcp.json](.mcp.json)).
No es un repo de código tradicional: no hay build/lint/test, y la fuente de verdad de cada
formulario es la base de datos — no el archivo que se ve en disco.

**Guía completa de cómo trabajar acá:** [CLAUDE.md](CLAUDE.md).

## Estructura

```
openspec/       # planificación spec-driven: changes/, specs/
JK3-ADA/Forms/  # formularios Low-Code montados (uno por checkout de desarrollador)
db-scripts/     # scripts SQL pendientes/aplicados — ver db-scripts/README.md
docs/           # notas, guías, resúmenes
playwright/     # testing E2E — ver docs/testing/
workspace/      # insumos temporales del ciclo SDD, sin versionar
```

## Flujo de trabajo

Un change se planifica e implementa siempre con las skills `jkmate-*` (nunca con los comandos
`openspec-*` del plugin, pelados) — cada `jkmate-*` agrega reglas propias de este repo (trazabilidad
con tarea/ticket, protocolo de compilación JK3, flujo seguro de `db-scripts/`) antes de delegar en
OpenSpec.

```
jkmate-propose  →  jkmate-apply  →  jkmate-archive
```

| Skill | Qué hace |
|---|---|
| `jkmate-propose` | Genera `proposal.md`, specs, `design.md`, `tasks.md` a partir de una tarea, un ticket o una descripción libre. |
| `jkmate-apply` | Implementa las tasks del change. |
| `jkmate-archive` | Sincroniza specs y archiva el change ya implementado. |
| `jkmate-update` | Ajusta un change existente — solo si cambió el alcance, no es un paso fijo. |
| `jkmate-explore` | Modo de pensar, sin implementar. Punto de entrada típico de un analista antes de comprometerse a un change. |

## Flujo Git

Git **no funciona sobre la unidad virtual** (`Z:\DESARROLLO`, montada por WinFsp) — es una
limitación conocida del VFS ([ada-vfs#4](https://github.com/JKmate-Software/ada-vfs/issues/4)).
Por eso cada desarrollador tiene también un clon físico en disco real del mismo repo, y ese es el
mecanismo oficial (no un workaround temporal):

**Setup, una sola vez por máquina:**
```
gh repo clone JKmate-Software/jk3-low-code
git config --global windows.appendAtomically false
```

La segunda línea es obligatoria, y hay que correrla aunque nunca pienses usar git sobre `Z:` —
alcanza con que algo lo haga sin que le pidas: la extensión de Git de VS Code con la carpeta abierta
en la unidad virtual (autofetch, refresh en background), un `git status` de una sesión de Claude
Code, cualquier GUI. WinFsp no implementa la apertura append-only (`FILE_APPEND_DATA` sin
`FILE_WRITE_DATA`) que Git for Windows usa desde 2.42 para que los appends a los reflogs sean
atómicos: sobre el VFS la escritura **falla en el flush y pierde los datos en silencio**, y de ahí
salen los índices corruptos. Con el flag en `false` Git vuelve al append clásico (abrir, seek al
final, escribir), que es lo que hizo en Windows durante quince años. Lo único que se resigna es la
atomicidad cuando dos procesos Git appendean el mismo archivo en el mismo instante: en el peor caso
queda una línea entreverada en `.git/logs/`, que es metadata de recuperación — nunca objetos, refs
ni el índice.

**Si el índice se corrompe igual**, desde el clon físico:
```
rm -f .git/index.lock .git/index && git reset
```
Reconstruye el índice desde HEAD sin tocar el working tree (se pierde solo el staging pendiente, no
los cambios). Después `git fsck` para descartar objetos truncados; si aparecen objetos corruptos eso
ya es re-clonar, no reparar.

**Por cada change**, alternando entre el clon físico y el VFS:
```
1. git pull                              (en el clon físico)
2. jkmate-propose → jkmate-apply → jkmate-archive   (en Z:\DESARROLLO)
3. git add -A && git commit -m "..." && git push    (en el clon físico)
```

## Setup inicial

1. **Plugin de Claude Code**
   ```
   /plugin install convenciones-jkmate@Jk3PluginClaude
   ```
   Mismo comando para actualizarlo cuando el marketplace
   ([Jk3PluginClaude](https://github.com/JKmate-Software/Jk3-plugin-claude)) tiene skills nuevas.
   Aplica en la próxima sesión, o de inmediato con `/reload-plugins`.

2. **Iniciales del desarrollador** — prefijan el nombre de cada change nuevo (ej.
   `ap-nombre-del-change`):
   ```
   cp .env.example .env
   ```
   Completar `DEV_INITIALS` en minúscula, sin puntos (ej. `ap`). `.env` es gitignoreado. Sin este
   paso, `jkmate-propose` funciona igual, solo que sin prefijo.

3. **Testing E2E (Playwright)** — opcional, solo si vas a correr la suite:
   - Instalar el toolchain (Node + `@playwright/test` + Chromium) **fuera del repo**, una sola vez
     por máquina. **Nunca** `npm install` dentro de `playwright/` (el disco está montado por WinFsp
     y corrompe los paquetes). Ver `docs/testing/instalador-playwright.md`.
   - Crear `playwright/local/<Instancia>.json` (gitignoreado) con host/puerto y credenciales:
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
     `porFormulario` es opcional, solo para overrides puntuales (clave = nombre de carpeta en
     `Forms/`). Detalle completo en `docs/testing/playwright-config.md`.

## MCP servers

- **`jk3-<Instancia>`**: VFS/API de JK3 (formularios, browsers, reportes, webservices) + acceso
  directo a Firebird. Cada instancia (`DESARROLLO`, `LOCAL`, ...) vive en su propia carpeta física
  de repo — checkout independiente, con su propio `.git`/`.mcp.json`/`.env` — así que
  [.mcp.json](.mcp.json) de este checkout declara un único server, sin ambigüedad con otras
  instancias.

  Para dar de alta una instancia nueva:
  1. Confirmar que existe en `JK3Instances` del `appsettings.json` de ADA (si no, agregarla ahí
     primero — es config de ADA, no de este repo).
  2. Declarar en `.mcp.json`:
     ```json
     "jk3-<Alias>": {
       "command": "C:\\jakemate\\ADA_VFS\\ADA-JK3-FS.exe",
       "args": ["--mcp", "--instance=<Alias>"]
     }
     ```
  3. Habilitar en `.claude/settings.local.json`, array `enabledMcpjsonServers`.
  4. Reiniciar la sesión de Claude Code.

- **`firebird-desarrollo`** y **`firebird-clientes`**: acceso SQL directo a Firebird con el fork
  [mcpFirebird](https://github.com/JKmate-Software/mcpFirebird) (≥ 2.10.0), con dos servers por rol
  (detalle en [.claude/skills/_shared/firebird-mcp.md](.claude/skills/_shared/firebird-mcp.md)):
  - `firebird-desarrollo`: **modo base única**, fijo en la base de desarrollo (la misma que usa
    `jk3-*`), con `ALLOW_RAW_SQL=true`. Todo `SELECT` sobre DESARROLLO va por acá, y es el único
    server que aplica scripts de `db-scripts/`, siempre con ok explícito del programador (ver
    [db-scripts/README.md](db-scripts/README.md)).
  - `firebird-clientes`: **modo registro**, sin base activa: atiende las bases de testing con datos
    de clientes, cada una con un alias, y toda llamada lleva `base: "<alias>"`. Sirve para validar
    casos puntuales y comparar estructuras contra desarrollo. El agente solo escribe ahí a pedido
    explícito del desarrollador, nunca como parte de `db-scripts/`.

  Setup, una sola vez por máquina — clonar y compilar **en disco real, fuera del repo y de la
  unidad virtual** (igual que Playwright, `npm install` sobre WinFsp corrompe los paquetes):
  ```
  cd D:\RutaRepos
  gh repo clone JKmate-Software/mcpFirebird
  cd mcpFirebird
  npm install
  npm run build
  ```
  Genera `dist/cli.js`, que es lo que invoca `.mcp.json`: se usa `node` contra el checkout local del
  fork, no `npx` (bajaría el paquete upstream). Para actualizarlo: `git pull`, `npm install` y
  `npm run build` de nuevo, y reiniciar la sesión de Claude Code.

  1. **Base de desarrollo**: host, puerto, archivo, usuario y charset salen de la entrada de la
     instancia en `C:\jakemate\ADA_VFS\appsettings.json` (`DbHost`, `DbPort`, `DbDatabase`, `DbUser`,
     `DbCharset`). El charset importa: con el equivocado, los literales acentuados dejan de matchear.
  2. **Registro de bases de clientes**, uno por usuario (sugerido
     `%USERPROFILE%\.jkmate\bases-firebird.json`; si se prefiere dentro del checkout, en la raíz como
     `bases-firebird.json`, que está gitignorado): un alias por base con host, puerto, archivo,
     usuario y charset. Formato en `mcpFirebird/examples/bases-firebird.example.json` y
     `docs/configuration.md` del fork. Los datos de cada base salen de la entrada de su instancia en
     `appsettings.json`, igual que en el paso 1. El registro **no lleva passwords**. Se recomienda
     **no incluir la base de desarrollo** en el registro: DESARROLLO siempre se usa por
     `firebird-desarrollo`.
  3. **Passwords** en variables de entorno del usuario: `setx FIREBIRD_PASSWORD <password>` (la toma
     `firebird-desarrollo` y, en el registro, las bases sin `passwordEnv`), y `passwordEnv` en las
     bases que usen otra (`setx FB_PASS_TEPIC <password>`). Después de `setx`, reiniciar VS Code /
     Claude Code para que el proceso herede la variable (si falta, el server la nombra en el error).
  4. **Declarar los servers** en `.mcp.json` (copiar de [.mcp.json.example](.mcp.json.example) y
     ajustar rutas y datos):
     ```json
     "firebird-desarrollo": {
       "command": "node",
       "args": [
         "D:\\RutaRepos\\mcpFirebird\\dist\\cli.js",
         "--host", "<DbHost>",
         "--port", "<DbPort>",
         "--database", "<DbDatabase>",
         "--user", "<DbUser>",
         "--charset", "<DbCharset>"
       ],
       "env": { "ALLOW_RAW_SQL": "true" }
     },
     "firebird-clientes": {
       "command": "node",
       "args": [
         "D:\\RutaRepos\\mcpFirebird\\dist\\cli.js",
         "--bases", "C:\\Users\\<usuario>\\.jkmate\\bases-firebird.json"
       ]
     }
     ```
     - Los nombres `firebird-desarrollo` y `firebird-clientes` son fijos: los skills `jkmate-*` los
       buscan así.
     - Sin `FIREBIRD_PASSWORD` en `env`: sale del entorno del usuario (paso 3). **Nunca** activar
       `MCP_FIREBIRD_SKIP_SAFETY_CHECK`.
     - `firebird-clientes` sin `--activa` (no hay base activa) y sin `ALLOW_RAW_SQL`. La escritura
       por base se va a definir en el registro del fork (versión en curso); mientras tanto, sin
       `ALLOW_RAW_SQL` el server rechaza INSERT/UPDATE/DELETE/DDL, aunque todavía deja pasar
       `EXECUTE PROCEDURE` / `EXECUTE BLOCK` (la barrera ahí es la regla de "solo a pedido
       explícito").
     - Para deshabilitar la escritura en DESARROLLO desde un checkout, quitar `ALLOW_RAW_SQL` de
       `firebird-desarrollo` y reiniciar la sesión: los scripts confirmados pasan a correrse a mano.
  5. Habilitar `firebird-desarrollo` y `firebird-clientes` en `.claude/settings.local.json`
     (`enabledMcpjsonServers`) y reiniciar la sesión.
  6. **Verificar**: `/mcp` muestra los dos servers conectados; prueba de lectura
     `SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE` en `firebird-desarrollo` y en `firebird-clientes`
     con `base: "<alias de un cliente>"`; `list-databases` de `firebird-clientes` lista los alias.

  **Migrar desde `firebird`** (un único server en modo registro con `--activa .firebird-activa`):
  reemplazarlo en `.mcp.json` por los dos servers del paso 4 (los datos de desarrollo salen de su
  entrada en el registro o de `appsettings.json`), sacar la base de desarrollo del registro, borrar
  `.firebird-activa`, actualizar `enabledMcpjsonServers` y reiniciar.

  **Migrar desde `firebird-lectura`/`firebird-escritura`** (o servers `firebird-<base>` por cliente):
  actualizar el fork a ≥ 2.10.0 (`git pull`, `npm install`, `npm run build`), armar el registro con
  las bases de clientes que tenían esos servers (pasos 2-3), reemplazar todos esos servers del
  `.mcp.json` por los dos del paso 4, sacar las passwords del `.mcp.json`, actualizar
  `enabledMcpjsonServers` y reiniciar.

  Con un `.mcp.json` viejo los skills no rompen: caen al fallback `query_database` de `jk3-*` (solo
  DESARROLLO) o a ejecución manual.

- **`mcp-tickets-jakemate`**: tickets de soporte JKmate, usado por `jkmate-explore`. No se
  configura en este repo — depende del setup global de Claude Code (`claude mcp` o `/mcp`).
