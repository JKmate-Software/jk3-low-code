# Proposal

Origen: `workspace/analisis-ada-vfs-vs-jk3openspec.md`, sección 7 (J1, J2, J3 y J4). Sin tarea ni
ticket asociados.

## Why

El release **ADA-JK3-FS 1.5.1.8** (tag `ada-vfs-v1.5.1.8`, ya en `main` de ADA e instalado en todo el
equipo) corrige tres comportamientos del VFS que este repo documenta como gotchas:

- El append por shell ahora funciona: ya no reemplaza el archivo entero.
- `.git` ya no se ve en `Z:\<Inst>\`.
- El salto de línea final de un evento ya no se recorta.

Con eso, parte de `CLAUDE.md`, el hook `bloquear-append-vfs.js` y la spec
`flujo-agente/escritura-segura-vfs` describen un VFS que ya no existe. Lo más urgente es la regla "una
diferencia de 1 byte que avisa Write es normal": ahora esa diferencia es un cambio real del archivo,
y la regla haría que el agente la pase por alto.

## What Changes

- **J1. Salto de línea final:** se quita de `CLAUDE.md` la regla de que una diferencia de 1 byte es
  normal. Se agrega un aviso: la primera vez que se lean con el release nuevo, los eventos guardados
  con `\n` final aparecen 1 byte más largos. Es esperable al compararlos contra copias viejas
  (`databases/`, capturas o snapshots).
- **J2. Append (BREAKING para el harness):**
  - Se quita de `CLAUDE.md` la prohibición "Nunca append por shell" y el incidente del 2026-10-01
    como motivo.
  - Se **retiran** `.claude/hooks/bloquear-append-vfs.js`, su test y su entrada en
    `.claude/settings.json`.
  - Se mantiene la regla de modificar un evento escribiendo el código completo y releyéndolo en frío,
    porque la compilación sigue sin detectar código perdido.
- **J3. Git sobre `Z:`:**
  - Se mantienen la regla `git -C "<REPO_REAL_PATH>"` y el hook `bloquear-git-vfs.js`.
  - Se actualiza el motivo en `CLAUDE.md`: con ADA ≥ 1.5.1, git desde `Z:` falla con "not a git
    repository" y ya no corrompe el índice.
  - La frase "la capa de escritura de WinFsp corrompe archivos (el mismo bug que rompe
    `npm install`)" se reescribe sin afirmar esa relación, que no está confirmada.
  - `git.ignoredRepositories` y `windows.appendAtomically false` quedan marcados como "solo necesario
    con ADA < 1.5.1", en `CLAUDE.md`, `README.md` y `tools/setup-entorno.ps1`. No se borran.
- `tools/setup-entorno.ps1` avisa (no falla) si el ADA instalado (`ada-release.json`) es anterior a
  1.5.1.
- **J4 (sin cambios):** la búsqueda del 2026-11-09 en el repo (sin `workspace/`, `archive/`,
  `JK3-ADA/` ni `databases/`) no encontró ninguna referencia a las tools de Pedidos ni a
  `catalogo_jakemate`. `db-scripts/` sigue siendo el único circuito de DDL.

**Fuera de alcance:**

- J5: la regla de `relaciones_controles` antes de `crear_evento_*` (espera N1 de ADA), la mitigación de
  `ORDEN` duplicado (N3) y los archivos genéricos en `JK3-ADA\` (D1).
- Sacar de `CLAUDE.md` las reglas de JS, red y layout (el resto de N7).
- `playwright/README.md` y las advertencias sobre `npm install` en `Z:`, que no se tocan hasta volver a
  probarlo con el release.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `flujo-agente/escritura-segura-vfs`:
  - Salen los requirements "El harness bloquea el append por shell sobre el VFS" y "El hook no
    bloquea escrituras legítimas".
  - En el requirement "CLAUDE.md documenta la escritura segura de eventos" salen los puntos (a), la
    prohibición del append, y (c), el recorte del salto de línea. Se agrega el aviso de los eventos
    1 byte más largos.
  - Se actualiza el `Purpose`.

## Impact

- **Código y archivos afectados:**
  - `CLAUDE.md`: secciones "Escritura sobre el VFS" y "Git — nunca a través de la unidad virtual".
  - `.claude/hooks/bloquear-append-vfs.js` y `.claude/hooks/bloquear-append-vfs.test.js`: se borran.
  - `.claude/settings.json`: hook `PreToolUse`.
  - `README.md`: "Flujo Git" y "Setup inicial", paso 3.
  - `tools/setup-entorno.ps1`: secciones "Git global", "VS Code: git.ignoredRepositories" y control
    de versión de ADA.
  - `openspec/specs/flujo-agente/escritura-segura-vfs/spec.md`, vía delta.
- **Formularios:** ninguno.
- **Tools MCP:** ninguna.
- **BD:** sin cambios de esquema.
- **Dependencias nuevas:** ninguna.
- **Compatibilidad:** el retiro del hook supone ADA ≥ 1.5.1 en toda máquina que use el repo. Con un
  ADA anterior, el append por shell vuelve a borrar código sin aviso y nada lo bloquea. El aviso de
  `setup-entorno.ps1` cubre ese caso.
