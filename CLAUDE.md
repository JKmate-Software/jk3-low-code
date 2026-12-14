# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Qué es este repositorio

No es un repo de código tradicional (no hay build/lint/test como tal). Es un **workspace de
JakeMate/JK3**, una plataforma Low-Code cuya base de datos se expone como un VFS (Virtual File
System) vía un servidor MCP (`ADA-JK3-FS.exe`, instancia `DESARROLLO`, declarado en `.mcp.json` como
`jk3-DESARROLLO`). Los archivos que se ven en disco (`form.json`, `form.html`, `eventos/*.js`, etc.)
son una proyección de filas de base de datos — la fuente de verdad es la BD, no el archivo. Todo
cambio estructural se hace invocando **tools MCP**, no editando archivos a mano (excepción: el
código JS de un evento ya existente).

Hay dos capas de trabajo que conviene distinguir:
1. **Planificación** (raíz del repo): flujo OpenSpec spec-driven, independiente de cualquier
   formulario puntual.
2. **Implementación** (`JK3-ADA/Forms/<id>-<nombre>/`): cada carpeta es un formulario Low-Code
   montado, con su propia guía canónica de desarrollo.

## Capa de planificación — OpenSpec (`openspec/`)

`openspec/config.yaml` fija `schema: spec-driven`. Los changes viven en `openspec/changes/<nombre>/`
(`proposal.md`, `specs/<capability>/spec.md`, `tasks.md`, opcionalmente `design.md`) y al terminarse
se archivan en `openspec/changes/archive/<fecha>-<nombre>/`, sincronizando el spec final a
`openspec/specs/<capability>/spec.md`.

Skills relevantes (usar el Skill tool, no reinventar el flujo a mano):
- **`jkmate-ticket-validate`**: solo a pedido del desarrollador. Separa la solución que pide el
  cliente ("habilitá el botón X") de su necesidad real, detecta reglas que cita y señales de alerta, y
  entrega un análisis (`docs/explorations/<ticket>-*-validacion.md`) más un mensaje para confirmar la
  necesidad con el cliente. `jkmate-explore`, `jkmate-client-validate` y `jkmate-propose` usan ese
  análisis si existe, pero nunca invocan este skill.
- **`jkmate-explore`**: dado un número de ticket de soporte JKmate (o una descripción libre de un
  problema, si no hay ticket), lo trae completo (`obtener_contexto_ticket`) vía el MCP
  `tickets-jkmate-mcp` y arranca `openspec-explore` con ese contexto ya cargado. Punto de entrada
  típico cuando el pedido viene de un ticket real o de un reclamo sin ticket todavía.
- **`openspec-explore`**: modo de pensar/investigar antes de comprometerse a un change.
- **`openspec-propose`**: genera todos los artefactos de planificación de un change (proposal, specs,
  tasks) en un solo paso — **solo planifica, nunca edita código ni implementa**.
- **`openspec-update-change`** / **`openspec-sync-specs`**: revisar/sincronizar artefactos de un
  change existente.
- **`openspec-apply-change`**: ejecuta las tasks de un change (implementación real).
- **`openspec-archive-change`**: archiva un change ya implementado.
- **`jkmate-form-checkout`**: solicitar autorización, tomar, enviar y liberar formularios contra el
  VCS de JK3 desde el agente (ADA ≥ 1.9.0), siempre buscando antes el estado en la central y con un ok
  explícito por operación. Enviar sube también las dependencias linkeadas que el desarrollador tiene
  tomadas y libera todo, como el IDE. `jkmate-apply` lo ofrece para los formularios del change no
  montados y `jkmate-archive` para enviar los que siguen tomados (el envío los libera).
- **`jkmate-form-catalogo`**: buscar formularios en la central (estado, quién lo tiene tomado),
  inspeccionarlos sin tomarlos (`JK3-ADA/Inspect/`) y crear un formulario común vacío con
  confirmación. Reglas comunes de ambos: `.claude/skills/_shared/vcs-formularios.md`.
- **`jkmate-dep-checkout`**: tomar, enviar y liberar métodos de webservice y browsers contra el VCS
  de JK3 desde el agente (ADA ≥ 1.11.0), sin solicitud de autorización y con un ok explícito por
  operación (tomar pisa la versión local con la de la central). `jkmate-apply` lo ofrece antes de
  modificar uno existente y `jkmate-archive` para enviar los que el change modificó y siguen tomados.
  Reportes y funciones externas siguen fuera del agente.

El flujo esperado es secuencial: (validar la necesidad, opcional) → explorar → proponer → aplicar →
archivar. No saltar a `openspec-apply-change`/editar código de un formulario si el change todavía no
tiene sus artefactos de planificación.

## Capa de implementación — `JK3-ADA/Forms/<codProceso>-<nombre>/`

Cada subcarpeta es un formulario Low-Code independiente. **Siempre leer `AGENTS.md` del formulario
antes de tocar nada dentro de él** — es el documento canónico (`CLAUDE.md`, `.cursorrules.md`,
`.cline.md` y `README_IA.md` dentro de cada formulario son solo punteros a ese `AGENTS.md`, no lo
dupliques ni asumas que están al día si `AGENTS.md` cambió). Ese archivo documenta, para ESE
formulario puntual: el catálogo de skills en `skills/`, los esquemas de control/eventos/propiedades,
y las dependencias ya linkeadas (`dependencias/dependencias.json`).

Reglas que son constantes en **todos** los formularios (confirmalas igual en el `AGENTS.md` puntual,
pero no deberían sorprenderte):

- **`form.json` y `form.html` son de solo lectura** (se regeneran en cada compilación). Todo cambio
  de estructura — controles, columnas de grilla — se hace con las tools MCP `crear_control` /
  `modificar_control` / `mover_control` / `eliminar_control` / `*_columna_grilla`.
- **Eventos**: para un evento nuevo, usar `crear_evento_formulario`/`crear_evento_control`/
  `crear_evento_columna_grilla` (el JS se persiste en la misma llamada). Para modificar el código de
  un evento **ya existente**, sí se puede editar directamente el `.js` en `eventos/` — el nombre de
  archivo codifica el ámbito (formulario/control/columna) y los IDs. Cómo escribirlo sin perder código
  y qué evento admite cada tipo de control: ver "Escritura sobre el VFS".
- **Escritura sobre el VFS** (estas reglas asumen ADA-JK3-FS ≥ 1.5.1; la versión instalada se
  consulta con `Get-Content "C:\jakemate\ADA_VFS\ada-release.json"`):
  - Un evento existente se modifica **escribiendo el código completo** y **releyéndolo en frío**
    contra el original: la compilación sale OK aunque falte código. Vale Edit/Write sobre el `.js` o
    volver a llamar `crear_evento_*` con el código entero (`PROC_SET_EVENTO_PROC_SIST_CTRL` no
    duplica: inserta una nueva versión, `COD_MODIFICACION + 1`, del mismo control y tipo de evento).
  - Con ADA ≥ 1.5.1 el VFS conserva el salto de línea final: una diferencia de bytes que avisa Write
    es un cambio real y se investiga. Los eventos guardados con `\n` final aparecen 1 byte más largos
    que sus copias leídas con un ADA anterior (`databases/`, capturas, snapshots); eso sí es esperable.
  - Antes de `crear_evento_control`/`crear_evento_columna_grilla`, confirmar que el tipo de evento
    figura en `relaciones_controles` de `skills/esquema-eventos.json` para ese tipo de control (en
    SELECTDATASET, `COD_TIPO_CONTROL` 17, se usa `onSelectItem`, no `change`): la tool no lo valida
    y no existe tool para borrar un evento.
- **Protocolo obligatorio de compilación**: las tools de estructura actualizan la BD al instante pero
  no regeneran `form.html`. Después de cualquier tanda de cambios: llamar `compilar_y_previsualizar`,
  esperar su respuesta (`exitoso: true`), y solo entonces revisar `form.json`/`form.html` con una
  lectura fresca (buscar el `ID` puntual en el archivo en vez de listar el árbol completo con
  `obtener_estado_formulario`, salvo que no tengas el VFS montado).
- **Seguridad de datos**: ningún DDL (crear/alterar tabla, procedure, vista, trigger, índice) ni
  `INSERT` se ejecuta contra la base fuera de este flujo (detalle en `db-scripts/README.md`):
  - Cuando un change de OpenSpec implica crear/modificar un objeto de BD, `jkmate-propose` escribe el
    SQL completo en `db-scripts/<NombreFormulario>/pendientes/<nombre>.sql` y la task lo referencia (si
    el change toca más de un formulario, algo raro, preguntar al desarrollador dónde ubicarlo).
  - `db-scripts/<Formulario>/` también tiene `rollback/` (estado previo, extraído antes de cualquier
    cambio destructivo sobre algo existente) y `datos-prueba/` (fixtures descartables, fuera de este
    flujo). Ver `db-scripts/README.md`.
  - **La confirmación explícita del programador es obligatoria** antes de ejecutar: `jkmate-apply`
    muestra todos los `.sql` del change en `pendientes/` (lista y contenido actual), con destino
    DESARROLLO, y un solo ok autoriza el grupo. No valen la aprobación del change ni un "seguí"
    genérico; cualquier cambio en el grupo después del ok exige un ok nuevo.
  - **Después del ok, lo aplica el agente** si `firebird-desarrollo` está conectado en la sesión,
    siempre en DESARROLLO: una sentencia por `execute-query`, en orden, parando al primer error. Los
    scripts de `db-scripts/` nunca se aplican en una base de cliente.
  - **Si no, lo corre el desarrollador a mano** en DESARROLLO (server no conectado o `SECURITY_ERROR`
    del filtro). `query_database` de `jk3-*` bloquea DDL: no sirve para aplicarlo.
  - En ambos casos, el script pasa a `aplicados/AAAAMMDD-nombre.sql` (con encabezado de trazabilidad)
    solo tras ejecutarse o tras confirmar el desarrollador que lo aplicó a mano.
  - Nunca se reescribe SQL para esquivar el filtro `validateSql` ni se activa
    `MCP_FIREBIRD_SKIP_SAFETY_CHECK`. Las passwords de base van en variables de entorno del usuario
    (`FIREBIRD_PASSWORD` o el `passwordEnv` de cada base), nunca en archivos versionados ni en el
    registro de bases. El login de sesión de `firebird-desarrollo` (`FIREBIRD_LOGIN_*`) va en el
    `.env` gitignorado.
  - Al aplicar, cada sentencia de un script del change lleva el parámetro `change` de
    `execute-query` (trazabilidad en `DB_AUDITORIA_CAMBIOS`); los `SELECT` no.
  - **Migración al archivar** (`jkmate-archive`): adoptar filas de auditoría sin change con
    `SPDB_ADOPTAR_CAMBIOS_CHANGE` de FirebirdMigraciones es la **única** escritura sobre DESARROLLO
    fuera de `db-scripts/`, y requiere su propia confirmación sobre las filas mostradas (nunca un
    `UPDATE` directo). Subir la migración al repositorio central (ClienteFlutterMigraciones) es una
    operación con efecto externo: requiere un ok explícito sobre la previsualización, distinto del ok
    de los scripts y de la aprobación del change o del archive.
- **Exploración acotada**: `listar_webservices`/`listar_browsers`/`listar_reportes` exigen `filtro`
  obligatorio (máx. 20 resultados); no existe forma de listar el catálogo completo. Ante algo sin
  pista clara: máximo 1-2 búsquedas puntuales con la mejor hipótesis (o revisar
  `dependencias/dependencias.json`) y, si no aparece, parar y preguntarle al humano — nunca encadenar
  búsquedas al azar en loop (cada llamada consume presupuesto real de la cuenta).
- **Red**: en JS de eventos, siempre usar `WebserviceJKMT.Ejecutar()` (stored procedures) o
  `WebapiJKMT.llamada()` (HTTP externo) — `fetch`/`XMLHttpRequest`/`$.ajax` directos están prohibidos
  (pierden la inyección del token de seguridad y el manejo de errores global).
- **Layout**: anchos se controlan exclusivamente vía la propiedad `RESPONSIVE` con clases Bootstrap
  (`col-md-4`, etc.), nunca con estilos en línea o anchos fijos.
- **Dependencias faltantes** (webservice/browser/reporte usado en un evento pero no declarado en
  `dependencias/dependencias.json`): solo se detectan/linkean a pedido o ante indicio concreto, nunca
  de forma automática, y siempre mostrando una tabla + pidiendo confirmación explícita antes de
  linkear.
- **Preferencias de diseño del proyecto** (qué control usar, validaciones, patrones de eventos,
  grillas, SPs y mensajes): `docs/convenciones/preferencias-formularios.md`.
- **Preferencias de reportes Stimulsoft** (se aplican siempre que se trabaja sobre un reporte,
  p. ej. revisar textos que el PDF puede cortar): `docs/convenciones/preferencias-reportes.md`.

`databases/<base>/` (gitignorado) es una copia **de solo lectura** de formularios de *otras* bases
(clientes como Plenitud u Honduras), bajada a mano por el desarrollador con el complemento de VS Code
Jk3App (conexiones en `.vscode/settings.json`). Sirve para leer/comparar HTML, JS y `schema.md` contra
DESARROLLO; **nunca se edita** (el complemento puede escribir de vuelta en esa base) y puede estar
desactualizada: ante la duda sobre el estado actual, consultar con `firebird-clientes` y
`base: "<alias del cliente>"` (solo lectura por criterio de esta sección: nunca se modifica nada ahí). La fuente de verdad de DESARROLLO sigue siendo `JK3-ADA/Forms/` vía `jk3-*`.

`JK3-ADA/Reportes/` y `JK3-ADA/Plantillas/` siguen el mismo esquema de checkout por
desarrollador que los formularios: solo aparecen montadas las carpetas que ya se tomaron en esta
instancia — no asumir que un reporte/plantilla existe en disco solo porque el formulario lo usa.

## Worktrees — no usar en este repo

Este repo tiene bloqueada la tool `EnterWorktree` (`permissions.deny` en `.claude/settings.json`) y
`worktree.bgIsolation` en `"none"`. Al delegar tareas con el Agent tool, **nunca** pasar
`isolation: "worktree"` en este repo (eso no lo bloquea la config, es a criterio del agente
orquestador). Motivo: `JK3-ADA/Forms|Reportes|Plantillas` usa un esquema de checkout por
desarrollador — solo están montadas las carpetas ya tomadas en esta instancia. Un worktree nuevo
partiría de un checkout vacío/desactualizado de esas carpetas, generando confusión (formularios que
"no existen" cuando sí existen en la instancia real) sin ningún beneficio, porque la fuente de verdad
de todos modos es la BD vía MCP, no el archivo en el worktree.

## Git — nunca a través de la unidad virtual

La unidad virtual (`Z:\<Instancia>`, montada con WinFsp) proyecta en vivo la carpeta real del repo
(p. ej. `D:\Desarrollo\_Repos\Jk3OpenSpec`; la ruta exacta depende de cada desarrollador). **Todo
comando git va contra la carpeta real, nunca a través de `Z:`**. Con ADA-JK3-FS ≥ 1.5.1, `.git`
no se ve en `Z:` y git desde ahí falla con "not a git repository". Con un ADA anterior, `.git` sí se
veía y `git status` reescribía `.git/index` a través del VFS: así quedó corrupto el índice el
2026-10-13 (`fatal: index file corrupt` / `unknown index entry format` vistos desde `Z:`, mientras
desde `D:` estaba sano).

- Lecturas desde un agente: `GIT_OPTIONAL_LOCKS=0 git -C "<carpeta real>" status --short` (igual
  para `diff`/`log`), así git no reescribe el índice.
- Escrituras (`add`, `commit`, `reset`, `stash`, `pull`...): solo con la carpeta real como directorio
  de trabajo. Si no sabés cuál es, preguntale al desarrollador; no la adivines ni caigas en `Z:`.
- La carpeta real sale de `REPO_REAL_PATH` en `.env` (ver `.env.example`). Con eso, una sesión que
  corre en `Z:` igual usa git con `git -C "<REPO_REAL_PATH>"`: así `jkmate-propose` y
  `jkmate-archive` ofrecen el commit y el push de solo su change (`.claude/skills/_shared/git-commit.md`).
- El hook `PreToolUse` `.claude/hooks/bloquear-git-vfs.js` bloquea cualquier git cuyo directorio
  efectivo (cwd, `cd` previo, `-C`, `--git-dir`, `--work-tree`) caiga en `Z:` (requiere `node`).
  Con ADA ≥ 1.5.1 su función es dar un mensaje más claro que "not a git repository", apuntando a
  `git -C "<REPO_REAL_PATH>"`.
- Solo necesario con ADA < 1.5.1: el panel Source Control de VS Code corre git por su cuenta
  (`git status` en background) y, con una ventana abierta sobre `Z:`, escribía `.git/index` a través
  del VFS. Eso se evita con `git.ignoredRepositories` en los settings de **usuario** de VS Code (no
  en `.vscode/settings.json`, que `Z:` comparte con `D:`); ver "Setup inicial" en `README.md`. Si
  el desarrollador reporta un índice corrupto, revisá su versión de ADA y recordáselo.
- Si git falla con un índice corrupto: no lo repares por tu cuenta. Pedile al desarrollador que, en la
  carpeta real, respalde y borre `.git\index` y corra `git reset` (no toca los archivos de trabajo), y
  que confirme con `git ls-files` que la cantidad coincide con `git ls-tree -r HEAD --name-only`.

## Documentación

Toda documentación (notas de tickets, resúmenes, guías, etc.) que no sea un `AGENTS.md`/`README_IA.md`
puntual de un formulario va dentro de la carpeta `docs/` en la raíz del repo, nunca suelta en la raíz.

## MCP servers

- **`jk3-<Instancia>`** (una por `JK3Instance` declarada en `appsettings.json` de
  `ADA-JK3-FS.exe`, p.ej. `jk3-DESARROLLO`): el VFS/API de la plataforma Low-Code — todas las
  tools `crear_*`/`modificar_*`/`listar_*`/`consultar_*` mencionadas arriba, más acceso directo a
  Firebird (`query_database`, `extract_ddl`, `get_dependencies`, `get_constraints`, `get_indices`,
  `search_objects`). Desde ADA 1.8 trae también el VCS de formularios: `buscar_formulario_vcs`,
  `solicitar_formulario_vcs`, `tomar_formulario_vcs` (solo con la solicitud aprobada por un admin,
  como en el IDE), `enviar_formulario_vcs` (desde 1.9.0 sube las dependencias tomadas y libera) y
  `liberar_formulario_vcs`; se usan a través de
  `jkmate-form-checkout`/`jkmate-form-catalogo`. Desde ADA 1.11 suma las de métodos de webservice y
  browsers (`buscar_*_disponibles_vcs`, `tomar_*_vcs`, `enviar_*_vcs`, `liberar_*_vcs`,
  `listar_*_tomados_vcs`), que se usan a través de `jkmate-dep-checkout`. Cada instancia tiene su propia carpeta física del repositorio (checkout
  independiente, con su propio `.git`, `.mcp.json`, `.claude/settings.local.json` y `.env`), así
  que cada `.mcp.json` declara un único server `jk3-*` — no hace falta resolver ambigüedad entre
  instancias.
- **`firebird-desarrollo`** (fork mcpFirebird en modo base única, fijo en la base de desarrollo,
  con `ALLOW_RAW_SQL=true`, declarado en el `.mcp.json` local): todo `SELECT` sobre DESARROLLO
  (fallback: `query_database` de `jk3-*`) y el único server que aplica scripts de `db-scripts/`,
  dentro del flujo de "Seguridad de datos".
- **`firebird-clientes`** (fork mcpFirebird en modo registro, sin base activa): bases de testing con
  datos de clientes, con `base: "<alias>"` explícito en cada llamada (alias de `list-databases`;
  preguntar si es ambiguo). Para consultar casos puntuales y comparar estructuras contra DESARROLLO;
  sin fallback. Escritura solo a pedido explícito del desarrollador, con su ok y fuera de
  `db-scripts/`. Las tools de metadatos de `jk3-*` (`get_dependencies`, `search_objects`,
  `extract_ddl`...) se siguen usando ahí. Detalle de ambos en `.claude/skills/_shared/firebird-mcp.md`.
- **`tickets-jkmate-mcp`** (conector de claude.ai, v2): tickets de soporte y tareas JKmate
  (`obtener_contexto_ticket`, `buscar_tickets`, `obtener_tarea`, `crear_tarea`...). La mecánica
  (quién es "yo" con `JKMATE_COD_DESARROLLADOR` del `.env`, previsualizar y confirmar, charset) está
  en la skill `tickets-jkmate-mcp` del plugin `mcp-integraciones-jkmate`, que también trae
  `crear-tarea-dev`. La trazabilidad en `proposal.md` y los mensajes de inicio y cierre, en
  `jkmate-tickets-ciclo` del plugin `flujo-openspec-jkmate`.
