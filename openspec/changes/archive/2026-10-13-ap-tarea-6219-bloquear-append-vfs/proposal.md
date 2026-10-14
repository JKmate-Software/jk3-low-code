**Tarea JKmate:** #6219 -- Crear skill de convenciones ADA (VFS JK3): prohibir append por shell sobre archivos del VFS

## Why

El VFS (ADA-JK3-FS sobre WinFsp) no respeta la escritura en modo append: `cat >>`, `echo >>` o
`Add-Content` sobre un `.js` de `eventos/` reemplazan el evento entero con solo el buffer escrito, sin
error, y la compilación posterior sale OK. El 2026-10-01, durante el change
`ap-ticket-74428-asignar-proveedor-multiseleccion`, un agente hizo `cat >> eventos/100385023-FORM_SCRIPTS.js`
en `100385023-reasignar_articulos` y se perdieron `cargarGrid()` y las variables `sucursal_sep`/`empresa_sep`
(se restauró desde un backup del HTML de producción). La regla hoy no está escrita en ningún lado del
repo; además, `crear_evento_control` acepta eventos que el tipo de control no admite (ya pasó dos veces
con `change` sobre SELECTDATASET) y no hay tool para borrarlos. El arreglo de fondo está en ada-vfs
(tarea #6317); este change pone la barrera del lado del repo mientras tanto.

## What Changes

- Nuevo hook `PreToolUse` versionado en `.claude/hooks/` y declarado en `.claude/settings.json`
  (matchers `Bash` y `PowerShell`) que bloquea los comandos de append por shell (`>>`, `Add-Content`,
  `Out-File -Append`, `tee -a`) cuyo destino está dentro del VFS (`JK3-ADA/` o la unidad virtual `Z:`),
  con un mensaje que explica el motivo y la forma correcta.
- Nueva regla en `CLAUDE.md` (reglas constantes de la capa de implementación): no usar append sobre el
  VFS; modificar un evento existente escribiendo el archivo completo y releyéndolo en frío contra el
  original; el recorte del salto de línea final es normal; antes de `crear_evento_*` consultar
  `relaciones_controles` (SELECTDATASET -> `onSelectItem`, no `change`).

## Capabilities

### New Capabilities
- `flujo-agente/escritura-segura-vfs`: reglas y barrera automática para que un agente no pierda código
  al escribir archivos del VFS, y para que no cree eventos que el tipo de control no admite.

### Modified Capabilities
(ninguna)

## Impact

- **Código/archivos afectados**: `.claude/settings.json` (bloque `hooks`), `.claude/hooks/bloquear-append-vfs.js`
  (nuevo), `CLAUDE.md` (sección "Capa de implementación").
- **Tools MCP para el cambio estructural**: ninguna (no toca formularios).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna.
- **Fuera de alcance**: cambios en ada-vfs (validación en `crear_evento_*`, tool para eliminar eventos,
  soporte o rechazo del append, plantilla de `AGENTS.md`), todo en la tarea #6317; el skill
  `ada-vfs-conventions` que proponía originalmente la tarea; el plugin `mcp-integraciones-jkmate`
  (obsoleto).
- **Efecto sobre otros desarrolladores**: el hook queda en `.claude/settings.json` versionado, así que
  aplica a todos los checkouts del repo al hacer pull. Requiere `node` en el PATH (ya lo exige
  `playwright/`).
