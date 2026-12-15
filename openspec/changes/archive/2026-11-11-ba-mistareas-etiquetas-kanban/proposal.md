**Tarea JKmate:** #6755 — Mejoras visuales en abm/misTareas: panel de etiquetas, badges y reubicación en kanban-card

## Why

La etiqueta personal de una tarea (capability `etiquetas-personales-usuario`) hoy se ve inconsistente
entre pantallas de `abm/misTareas`: en el modal de selección aparece como texto plano sin agrupar en
un panel, y en la `kanban-card` compite por espacio en la fila de cabecera (junto al número de ticket
y la razón social) en vez de acompañar a la fecha de compromiso, que es el dato con el que más se
relaciona visualmente. Además hay dos reportes de que la etiqueta mostrada/precargada en los modales
de detalle y edición no refleja siempre la tarea realmente abierta.

## What Changes

- El modal `#modal-select-etiqueta` envuelve su grilla `grillaSelEtiqueta` en un panel con clase
  `panel-sin-header` (mismo patrón ya usado en otros paneles sin encabezado del formulario).
- En esa grilla, la columna `NOMBRE` deja de mostrar texto plano y renderiza el nombre de la etiqueta
  dentro de un `badge-<color>` (vía evento `onPintarCelda` de columna), igual que ya se hace en el
  listado de "Etiquetas" propias (`renderizarEtiquetasPersonales`).
- En la `kanban-card`, la etiqueta se quita de la fila de cabecera (`#D-<cod>` / `#T-<ticket>` /
  razón social) y pasa a la columna donde hoy está la fecha de compromiso, debajo de esta.
- Esa etiqueta en la `kanban-card` deja de usar `badge-<color>` y pasa a usar `text-<color>` (clase
  ya definida por la capability `etiquetas-personales-usuario` para que el color de texto coincida
  con el `color` de su badge equivalente), con el ícono `<div class="icon-tag"></div>` a la izquierda,
  ambos pintados del color de la etiqueta.
- Se verifica y, si corresponde, se corrige: (a) que el modal de detalle de tarea muestre siempre la
  etiqueta real de la tarea abierta (no una fija), y (b) que el modal de edición, abierto desde el
  detalle, precargue el select de etiqueta con la etiqueta ya asignada a esa tarea.

## Capabilities

### New Capabilities

(ninguna — todo el alcance cae dentro de la capability existente de abajo)

### Modified Capabilities

- `misTareas/etiquetas-personales-usuario`: agrega requirements de presentación (panel + badge en
  la grilla del selector, reubicación con `text-<color>` + ícono en la kanban-card) y de
  consistencia de datos (etiqueta correcta en los modales de detalle/edición).

## Impact

- **Formulario afectado**: `abm/misTareas` (`JK3-ADA/Forms/170421183-misTareas/`).
  - Estructura: control `modal-select-etiqueta` → `grillaSelEtiqueta` (`COD_PROCESO_SISTEMA_CONTROL`
    170772682 → 170772683, `form.json:2339-2420`).
  - Eventos JS: `170421183-FORM_SCRIPTS.js` — generador de `kanban-card` (función de render, línea
    ~891-937), `verDetalleTarea` (línea ~652, precarga de detalle + edición), evento de columna
    `NOMBRE` de `grillaSelEtiqueta` (nuevo `onPintarCelda`).
- **Tools MCP para el cambio estructural**: `crear_control` (nuevo PANEL `panel-sin-header` como
  padre), `mover_control` (reubicar `grillaSelEtiqueta` dentro del panel nuevo),
  `crear_evento_columna_grilla` (nuevo `onPintarCelda` en columna `NOMBRE`). Edición directa del
  `.js` ya existente (`170421183-FORM_SCRIPTS.js`) para la kanban-card y `verDetalleTarea`, por ser
  eventos ya existentes.
- **Cambios de BD**: sin cambios de esquema (no hay tareas de BD en este change).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — no se introduce ningún
  webservice/browser/reporte nuevo, solo presentación sobre datos (`ETIQUETA_NOMBRE`,
  `ETIQUETA_COLOR`, `COD_ETIQUETAS_PERSONALES`) que la tarea ya trae.
