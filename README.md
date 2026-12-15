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
| `jkmate-archive` | Sincroniza specs, archiva el change ya implementado y, si aplicó DDL en DESARROLLO, ofrece subir su migración al repositorio central con ClienteFlutterMigraciones (previsualización y ok explícito). |
| `jkmate-update` | Ajusta un change existente — solo si cambió el alcance, no es un paso fijo. |
| `jkmate-explore` | Modo de pensar, sin implementar. Punto de entrada típico de un analista antes de comprometerse a un change. |

## Flujo Git

Git **no se usa sobre la unidad virtual** (`Z:\DESARROLLO`, montada por WinFsp). Con ADA-JK3-FS
≥ 1.5.1, `.git` no se ve en `Z:` y git desde ahí falla con "not a git repository"; con un ADA
anterior, git sobre `Z:` corrompía el índice
([ada-vfs#4](https://github.com/JKmate-Software/ada-vfs/issues/4)). Por eso cada desarrollador tiene también un clon físico en disco real del mismo repo, y ese es el
mecanismo oficial (no un workaround temporal):

**Setup, una sola vez por máquina:**
```
gh repo clone JKmate-Software/jk3-low-code
git config --global windows.appendAtomically false
```

La segunda línea solo es necesaria con ADA < 1.5.1: con 1.5.1 el append funciona sobre el VFS y
`.git` no se ve en `Z:`, así que el ajuste queda como defensa inofensiva (`setup-entorno.ps1` lo
aplica igual). Con un ADA anterior hay que correrla aunque nunca pienses usar git sobre `Z:` —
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

**Panel de git de VS Code (Source Control)**, solo con ADA < 1.5.1: si tenés una ventana de VS Code abierta sobre `Z:`, la
extensión de Git corre `git status` sola (al cambiar un archivo, al tomar foco) y escribe
`.git/index` a través del VFS. El hook de Claude Code que bloquea git sobre `Z:` no la alcanza: es
otro proceso. Hay que decirle a VS Code que ignore el repo visto por `Z:` (ver "Setup inicial",
paso 3).

**Por cada change**, alternando entre el clon físico y el VFS:
```
1. git pull                              (en el clon físico)
2. jkmate-propose → jkmate-apply → jkmate-archive   (en Z:\DESARROLLO)
3. commit y push de solo ese change
```
El paso 3 lo ofrecen `jkmate-propose` (al terminar la propuesta) y `jkmate-archive` (al archivar),
con tu ok: corren `git -C "<REPO_REAL_PATH>"` contra el clon físico aunque la sesión esté en `Z:`, y
el commit lleva solo las rutas del change (detalle en `.claude/skills/_shared/git-commit.md`). Sin
`REPO_REAL_PATH` en `.env` te dejan los comandos para pegar en una terminal abierta en el clon
físico. También podés commitear a mano desde el clon físico (terminal o VS Code abierto en `D:`).

## Setup inicial

**Automático**: [tools/setup-entorno.ps1](tools/setup-entorno.ps1) hace los pasos de esta sección y
de "MCP servers" (requisitos, CLI de OpenSpec, `windows.appendAtomically`, clon, fork mcpFirebird
3.1.0+, `.env`, configuración de migraciones, `git.ignoredRepositories` de VS Code, registro
de bases + hardlink, `.mcp.json` desde `appsettings.json` de ADA, `enabledMcpjsonServers`,
passwords en variables de usuario, plugin y, opcionalmente, Playwright). Es idempotente: solo toca
lo que falta o difiere, muestra la diferencia y pide confirmación antes de cada cambio. Se corre
siempre desde la carpeta real del clon, nunca desde `Z:` (aborta si la ruta cae en la unidad virtual).

- **Desde cero** (con ADA, WinFsp, git, gh y Node ya instalados, y `gh auth login` hecho):
  ```
  gh repo clone JKmate-Software/jk3-low-code D:\Desarrollo\_Repos\Jk3OpenSpec
  powershell -ExecutionPolicy Bypass -File D:\Desarrollo\_Repos\Jk3OpenSpec\tools\setup-entorno.ps1 -Modo Inicializar -Instancia DESARROLLO
  ```
- **Actualizar** un checkout existente (pull, rebuild del fork, plugin, revisar config):
  ```
  powershell -ExecutionPolicy Bypass -File D:\Desarrollo\_Repos\Jk3OpenSpec\tools\setup-entorno.ps1
  ```
- `-SoloVerificar` informa sin cambiar nada; `-Si` no pregunta en cada paso (las passwords se piden
  igual); `-ConPlaywright` suma el toolchain E2E; `-RepoPath`, `-McpFirebirdPath`, `-RegistroBases`
  e `-Iniciales` pisan los valores por defecto (`SpecsPath` de la instancia en ADA, las rutas que ya
  usa `.mcp.json`); `-CodDesarrollador` completa `JKMATE_COD_DESARROLLADOR` sin preguntarlo.

También completa `REPO_REAL_PATH` y `JKMATE_COD_DESARROLLADOR` (lo pide si está vacío) en `.env` y agrega `<MountPoint>\<Instancia>` a
`git.ignoredRepositories` en los settings de usuario de VS Code (pasos 2 y 3 de abajo; deja respaldo
en `settings.json.bak`; solo necesario con ADA < 1.5.1, pero se aplica igual porque no hace daño).
También avisa si el ADA instalado (`C:\jakemate\ADA_VFS\ada-release.json`) es anterior a 1.5.1, y
si es anterior a 1.9.0: desde esa versión `jk3-<Instancia>` trae las tools para solicitar
autorización, tomar, enviar y liberar formularios desde el agente con el comportamiento que asumen los
skills `jkmate-form-checkout` y `jkmate-form-catalogo` (enviar sube las dependencias tomadas y libera
todo, como el IDE). También avisa si es anterior a 1.11.0: desde esa versión trae las tools para
tomar, enviar y liberar métodos de webservice y browsers (skill `jkmate-dep-checkout`). Además agrega
a `permissions.allow` de `.claude\settings.local.json` las consultas al VCS, de solo lectura
(`mcp__jk3-<Instancia>__buscar_formulario_vcs`, `buscar_metodos_webservice_disponibles_vcs`,
`buscar_browsers_disponibles_vcs`, `listar_metodos_webservice_tomados_vcs` y
`listar_browsers_tomados_vcs`); las demás operaciones siguen pidiendo permiso. Si `.env` define `DELPHI_SRC_PATH` (código Delphi, paso 5),
agrega esa carpeta a `permissions.additionalDirectories`.

Solicitar autorización desde el agente (y todas las operaciones de `jkmate-dep-checkout`) usa además
el webservice VCS con token: cargá
`VcsWsApiKey`/`VcsWsApiSecret` (los provee JakeMate) en `ConfiguradorADAVFS`, opción "Configurar VCS
de formularios". El MCP `jk3-<Instancia>` es un proceso aparte del servicio ADAJK3FS y lee esa
configuración solo al arrancar: después de cargar o cambiar las credenciales, reconectalo con `/mcp`
(reiniciar el servicio no alcanza). Si la solicitud responde `DATOS DE AUTENTICACION INVALIDOS`, el
par key/secret no es válido o el MCP sigue con el anterior.

Para las migraciones de `jkmate-archive` revisa el login de sesión de `firebird-desarrollo`
(`FIREBIRD_LOGIN_*`: avisa si falta, falla si hay solo una de las dos) y ClienteFlutterMigraciones:
si `CF_MIGRACIONES_EXE` está vacío y la app está instalada en la ruta por defecto
(`%LOCALAPPDATA%\Programs\Cliente de Migraciones\cliente_flutter_migraciones.exe`), ofrece
completarlo; controla que la versión sea 1.3.0 o superior y que `CF_MIGRACIONES_CONEXION` no esté
vacío. La clave de login y la sesión de la app no las toca.

Queda a mano: instalar ADA/WinFsp y dar de alta la instancia en `appsettings.json`, autorizar
`tickets-jkmate-mcp` en claude.ai, pedir el alta en `DB_USUARIOS` y cargar la clave de login en
`.env`, instalar ClienteFlutterMigraciones y dejar en ella una sesión guardada en modo Individual,
reiniciar VS Code / Claude Code y probar los servers con `/mcp`.

**Manual**, paso a paso:

1. **Plugin de Claude Code**
   ```
   /plugin install convenciones-jkmate@Jk3PluginClaude
   ```
   Mismo comando para actualizarlo cuando el marketplace
   ([Jk3PluginClaude](https://github.com/JKmate-Software/Jk3-plugin-claude)) tiene skills nuevas.
   Aplica en la próxima sesión, o de inmediato con `/reload-plugins`.

2. **`.env`: iniciales y carpeta real** (`.env` es gitignoreado):
   ```
   cp .env.example .env
   ```
   - `DEV_INITIALS`: en minúscula, sin puntos (ej. `ap`). Prefija el nombre de cada change nuevo
     (ej. `ap-nombre-del-change`). Sin esto, `jkmate-propose` funciona igual, solo que sin prefijo.
   - `REPO_REAL_PATH`: la carpeta del clon físico, **nunca** la de `Z:` (ej.
     `D:\Desarrollo\_Repos\Jk3OpenSpec`). Con esto `jkmate-propose` y `jkmate-archive` pueden
     commitear y pushear su change aunque la sesión corra en `Z:`. Sin esto, solo te dejan los
     comandos para pegar.
   - `JKMATE_COD_DESARROLLADOR`: tu código de desarrollador en `tickets-jkmate-mcp` (pedile a Claude
     "listá los desarrolladores" si no lo sabés). El conector de claude.ai identifica al dueño de la
     cuenta de Claude, que puede ser compartida: con esto, "creame una tarea a mí" o "mis tareas" se
     resuelven con vos y no con el dueño de la cuenta. Sin esto, el agente pregunta quién sos.
   - `FIREBIRD_LOGIN_COD_USUARIO_DB` y `FIREBIRD_LOGIN_CLAVE`: login de sesión de
     `firebird-desarrollo` contra FirebirdMigraciones (`SPDB_LOGIN_USUARIO`), para que los DDL que
     aplica el agente queden en `DB_AUDITORIA_CAMBIOS` con tu usuario y no como ANONIMO. Antes tenés
     que estar dado de alta en `DB_USUARIOS` de DESARROLLO (lo hace quien administra
     FirebirdMigraciones); el código es tu `COD_USUARIO_DB` ahí. El fork lee el `.env` de la raíz del
     repo al arrancar: después de editarlo, **reiniciá el server MCP** (`/mcp` → reconectar, o
     reiniciar Claude Code). Si falta una de las dos, toda consulta de `firebird-desarrollo` falla
     con un error que la nombra; si faltan las dos, no hay login. La clave va solo acá (o en una
     variable de entorno de usuario con el mismo nombre, que gana sobre `.env`), nunca en un archivo
     versionado.
   - `CF_MIGRACIONES_EXE` y `CF_MIGRACIONES_CONEXION`: ruta del ejecutable de
     ClienteFlutterMigraciones (1.3.0 o superior, con los modos `--subir` y `--pendientes`) y nombre de la conexión
     Cliente que apunta a DESARROLLO en esa app. Los usa `jkmate-archive` para subir la migración del
     change al archivarlo. Requiere una sesión guardada en la app (modo Individual). Sin esto,
     `jkmate-archive` archiva igual y avisa que la migración queda para subir a mano.

     Cómo funciona al archivar: `jkmate-archive` busca en `DB_AUDITORIA_CAMBIOS` los DDL del change
     (los que `jkmate-apply` etiquetó con el parámetro `change` de `execute-query`), te ofrece adoptar
     los que quedaron sin etiqueta (aplicados a mano, por ejemplo), corre la app en modo
     `--subir --dry-run` y te muestra la previsualización: filas por objeto, las arrastradas por RN-01,
     conflictos de hash y los códigos de proceso de los formularios del change. Sube solo con tu ok
     explícito sobre esa previsualización; con conflictos no ofrece la subida (se resuelven en la app).
     Detalle en `db-scripts/README.md`, "Trazabilidad y migración".

     Migraciones pendientes en la base local: `jkmate-explore`, `jkmate-propose` y `jkmate-apply`
     corren la app en modo `--pendientes` (solo lectura) para avisar si el repositorio central tiene
     scripts sin aplicar en tu base, filtrados por los procesos, tablas y SPs del change cuando hay
     uno. Usa las mismas dos variables y la misma sesión que `--subir`, sin variables nuevas, y
     requiere ClienteFlutterMigraciones **1.3.0 o superior** (con una versión anterior los skills
     avisan en una línea y siguen). Los pendientes se aplican desde la GUI ("Aplicar a esta base"),
     nunca desde un skill. Detalle en `.claude/skills/_shared/migraciones-pendientes.md`.

3. **VS Code: que el panel de git ignore `Z:`** — solo necesario con ADA < 1.5.1, si alguna vez
   abrís VS Code sobre la unidad virtual (con 1.5.1 `.git` no se ve en `Z:`). `Ctrl+Shift+P` → "Preferences: Open User Settings (JSON)" y agregar la raíz del
   repo vista por `Z:` (la de tu instancia; con `\\` en JSON):
   ```json
   "git.ignoredRepositories": ["Z:\\DESARROLLO"]
   ```
   - Va en los settings de **usuario**, no en `.vscode/settings.json`: `Z:` proyecta la misma
     carpeta, así que ese archivo es el mismo en las dos ventanas y apagaría git también en `D:`.
   - Si ya hay una lista, sumá la ruta a la existente. Recargá la ventana (`Developer: Reload
     Window`).
   - Para verificar: en la ventana de `Z:` el panel Source Control no muestra el repo; en la de
     `D:` sigue igual. Si usás GitLens u otra extensión que llame a git, confirmá que tampoco lo
     tome.

4. **Testing E2E (Playwright)** — opcional, solo si vas a correr la suite:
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

5. **Código Delphi (JEDI VCS)** — opcional: copia local de solo lectura del sistema Delphi más un
   índice de SPs y formularios, para que los skills reporten los consumidores Delphi de un SP que un
   change modifica y puedan leer un formulario Delphi como referencia. Requiere `jvcs.exe`, un
   usuario JVCS de solo lectura, completar `DELPHI_SRC_PATH` y `JVCS_*` en `.env`, la password en la
   variable de usuario `JVCS_PASSWORD` y registrar la tarea programada diaria. Después, volvé a
   correr `tools/setup-entorno.ps1` para que agregue `DELPHI_SRC_PATH` a
   `permissions.additionalDirectories`. Paso a paso en
   [tools/delphi-sync/README.md](tools/delphi-sync/README.md).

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

  Setup, una sola vez por máquina — bajar el compilado del último
  [release](https://github.com/JKmate-Software/mcpFirebird/releases) **en disco real, fuera del repo
  y de la unidad virtual** (igual que Playwright, `npm` sobre WinFsp corrompe los paquetes):
  ```
  cd D:\RutaRepos
  gh release download -R JKmate-Software/mcpFirebird --pattern "*.zip" --dir mcpFirebird-zip
  Expand-Archive mcpFirebird-zip\*.zip -DestinationPath mcpFirebird
  cd mcpFirebird
  npm ci --omit=dev
  ```
  Trae `dist/cli.js`, que es lo que invoca `.mcp.json`: se usa `node` contra la copia local del
  fork, no `npx` (bajaría el paquete upstream). Para actualizarlo, correr `setup-entorno.ps1` (baja
  el release nuevo si lo hay) y reiniciar la sesión de Claude Code. Quien desarrolla el MCP puede
  tener en esa carpeta un clon del repo: el script lo detecta por `.git` y lo actualiza con
  `git pull` + `npm install` + `npm run build`.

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
     - **Tenerlo a mano en el explorador sin moverlo del perfil**: un hardlink dentro del checkout
       (no pide permisos de administrador, a diferencia del symlink; ambos archivos tienen que estar
       en el mismo disco). Crearlo en la carpeta real, nunca a través de `Z:`:
       ```powershell
       New-Item -ItemType Directory "<carpeta real>\.config-local"
       New-Item -ItemType HardLink -Path "<carpeta real>\.config-local\bases-firebird.json" -Target "<ruta del registro>"
       ```
       Queda gitignorado por la regla `bases-firebird.json` y se ve en `Z:\<Instancia>\.config-local\`.
       `.mcp.json` sigue apuntando al original. Si un editor guarda reemplazando el archivo (borrar
       y recrear), el link se corta sin aviso y quedan dos copias: la que vale es la del `--bases`.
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

- **`tickets-jkmate-mcp`**: tickets de soporte y tareas JKmate, usado por `jkmate-explore` y
  `crear-tarea-dev`. No se configura en este repo — es un conector de claude.ai (se autoriza en la
  configuración de conectores de la cuenta).
