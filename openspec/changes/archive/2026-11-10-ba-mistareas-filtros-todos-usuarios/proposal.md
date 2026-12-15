**Tarea JKmate:** #6207 -- misTareas: BTN_FILTROS visible para todos, ocultar filtro Desarrollador a no-admin

## Why

En `abm/misTareas` (`170421183-misTareas`), el panel de filtros (`COLLAPSE_FILTROS`) se oculta hoy
por completo a cualquier usuario no administrador porque el gate de `_usuario.ES_ADMIN` está
aplicado sobre todo el botón `BTN_FILTROS`. De los filtros del panel, el único que efectivamente
expone datos de otro desarrollador es el select "Desarrollador" (`CONTROL_FORM_17042370`) -- el
resto (Prioridad, Estado, Tipo, Empresa, Código de tarea, fechas) no tiene relación con esa
capacidad y hoy le es negado sin motivo a cualquier usuario no-admin.

## What Changes

- `BTN_FILTROS` pasa a mostrarse siempre, sin condicionar su visibilidad a `_usuario.ES_ADMIN`.
- El select "Desarrollador" (`CONTROL_FORM_17042370`), dentro de `COLLAPSE_FILTROS`, se oculta
  cuando `_usuario.ES_ADMIN !== 1` (ausente o `0`), y se muestra normalmente cuando `ES_ADMIN === 1`
  -- el gate se mueve del botón al control puntual.
- Un usuario no-admin puede usar el resto de los filtros del panel (Prioridad, Estado, Tipo,
  Empresa, Código de tarea, fechas) y buscar con ellos con normalidad, igual que ya podía un admin.
- El filtro de desarrollador sigue forzado al desarrollador logueado para no-admin: sin el select
  visible, no tiene forma de pedir otro desarrollador.
- **BREAKING** (comportamiento, no firma): se encontró un segundo gate por `ES_ADMIN` en
  `170421183-FORM_SCRIPTS.js` (líneas 77-83) que hoy resetea **todos** los filtros recibidos por URL
  (no solo el de desarrollador) para cualquier usuario no-admin, con un comentario explícito de que
  "los filtros del panel son exclusivos de administradores" -- supuesto que este change invierte.
  Pasa a dar paridad total: para no-admin solo se ignoran/limpian los parámetros de URL
  `desarrollador`/`desarrolladorNombre`; el resto de los filtros de la URL (prioridad, estado, tipo,
  empresa, código de tarea, fechas) se restauran igual que para un admin. Ídem el gate de
  `170421183-FORM_ONLOAD.js` (línea 118) que hoy solo expande `COLLAPSE_FILTROS`/restaura filtros
  desde la URL si `ES_ADMIN === 1`: deja de estar condicionado a `ES_ADMIN`, salvo la restauración
  puntual del valor del select Desarrollador. Ver design.md para el detalle línea a línea.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/filtro-desarrollador-admin`: reemplaza el requirement "Visibilidad del botón de
  filtros solo para administradores" por uno nuevo que separa la visibilidad de `BTN_FILTROS`
  (siempre visible) de la del select "Desarrollador" (solo admin), y extiende la restauración de
  filtros desde URL para que los filtros no-exclusivos también apliquen a usuarios no-admin.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` (`abm/misTareas`,
  `COD_PROCESO_SISTEMA` 170421183):
  - `eventos/170421183-FORM_ONLOAD.js` (líneas ~108-140): bloque de ocultamiento de `BTN_FILTROS`/
    `BTN_ARCHIVADOS` condicionado a `ES_ADMIN`, y bloque de restauración de filtros desde URL /
    expansión de `COLLAPSE_FILTROS`.
  - `eventos/170421183-FORM_SCRIPTS.js` (líneas ~77-97): gate de `ES_ADMIN` que limpia o restaura
    los filtros de la URL.
  - `eventos/170421183-170422532-BTN_LIMPIAR_FILTROS_CLICK.js`: forzar el filtro de desarrollador
    al propio usuario (en vez de vaciarlo) para no-admin, y sumar la llamada a
    `actualizarBadgesFiltroDesarrollador()` que faltaba (hallazgo en vivo, ver design.md -
    Decisión 5).
  - Son eventos ya existentes: se editan directamente los `.js` en `eventos/`, no hace falta
    `crear_evento_formulario`.
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `CONTENEDOR_BOTONES_FILTRO`
  (170422531, `RESPONSIVE: "col-auto ms-auto"` → `"col-12"`) -- pedido puntual del desarrollador
  durante la verificación en vivo, sin relación con la admin-exclusividad (ver design.md -
  Decisión 5). No se agregan, modifican ni eliminan columnas de grilla.
- **Cambios de BD**: sin cambios de esquema (sin DDL ni INSERT).
- **Dependencias nuevas**: ninguna -- no se linkea ningún webservice/browser/reporte nuevo.
- **Coordinación con otros changes en vuelo sobre el mismo formulario/capability** (ninguno
  archivado todavía, según `openspec/changes/`):
  - `ba-mis-tareas-filtros-popover` (tarea #6161): cambia el mecanismo visual de apertura de
    `COLLAPSE_FILTROS` (de collapse a popover) anclado a `BTN_FILTROS`, y su proposal.md asume
    explícitamente que "la visibilidad de `BTN_FILTROS` según `_usuario.ES_ADMIN`" no cambia -- ese
    supuesto queda desactualizado una vez archivado este change. Avisar al desarrollador para
    secuenciar o actualizar ese change antes de aplicarlo.
  - `ba-sync-badges-mistareas` (tarea #6175): toca las mismas líneas ~118-140 y ~144-160 de
    `FORM_ONLOAD.js` (restauración de filtros desde URL y handlers de los badges "Mis tareas"/"Todo
    el equipo"). Ambos changes editan el mismo rango de líneas del mismo archivo -- aplicar en
    secuencia (no en paralelo sin rebase manual) para evitar pisarse cambios.
  - `ba-mistareas-encurso-filtro-limite-permisos` (tarea #6142): modifica la misma capability
    (`misTareas/filtro-desarrollador-admin`) pero un requirement distinto (columna `EN_CURSO` y
    límite por desarrollador dueño); no toca `BTN_FILTROS` ni el select Desarrollador. Sin
    solapamiento de líneas, coexiste sin problema.
