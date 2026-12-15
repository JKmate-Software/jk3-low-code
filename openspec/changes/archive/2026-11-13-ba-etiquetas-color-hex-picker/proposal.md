**Tarea JKmate:** #6783 -- Etiquetas de tareas con color de fondo hexadecimal libre (color picker) y texto auto-contrastado

## Why

El selector de color de etiquetas personales en `abm/misTareas` (#modal-etiquetas) limita al usuario
a 7 colores predefinidos (`badge-*` de `plantilla.css`), sin poder elegir un color propio. Se pide
reemplazar ese selector por un color picker hexadecimal libre para el fondo del badge, derivando el
color de texto automáticamente (misma gama, con luminosidad ajustada para contraste) en vez de que
el usuario también tenga que elegirlo.

## What Changes

- En `#modal-etiquetas`, quitar los 7 círculos de color predefinido (`.circulo-color-etiqueta`) del
  selector y dejar solo el círculo "sin color" (`.circulo-sin-color`) más un ícono de paleta nuevo.
- El ícono de paleta abre un popover de Bootstrap con un color picker simple (cuadro
  saturación/luminosidad + barra de matiz, sin control de opacidad) que elige el color de FONDO.
  El preview del ícono muestra el fondo elegido con el texto ya derivado.
- `#INPUT_COLOR_ETIQUETA` / `P_COLOR` pasan de nombre de color (ej. `"amarillo"`) a hexadecimal de
  fondo (ej. `"#ffcc00"`). **BREAKING** para cualquier consumidor que asuma un nombre de color en la
  columna `COLOR` de `ETIQUETAS_PERSONALES`.
- Nueva función JS compartida que, dado un hex de fondo, deriva el hex de texto en HSL (mismo H/S,
  L desplazada según claro/oscuro) — no se persiste, se calcula siempre en el cliente.
- Todos los puntos de render que hoy arman `badge-<color>`/`text-<color>` a partir de
  `etiqueta.COLOR` (modal de administración de etiquetas, detalle de tarea, picker de asignación de
  etiqueta, filtro de etiquetas, columna de etiquetas del Kanban) pasan a usar
  `style="background-color: <hex>; color: <hex-derivado>"` inline, vía la función compartida.
- Validación de hexadecimal antes de guardar (rechazo con aviso si no es un hex válido).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `misTareas/etiquetas-personales-usuario`: el selector de color deja de ser de paleta fija
  (`badge-*`) y pasa a ser un picker hexadecimal libre de fondo con texto auto-derivado; todos los
  requirements que describen el selector de círculos predefinidos, las clases `.text-<color>` y el
  render vía `badge-<color>`/`text-<color>` (incluida la kanban-card) cambian a estilo inline
  `background-color`/`color` calculado desde el hex guardado.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  — funciones `limpiarFormularioEtiqueta`, `crearEtiquetaPersonal`, `renderizarEtiquetasPersonales`,
  `renderizarEtiquetasDetalleTarea`, `cargarGrillaSelEtiqueta`, `cargarGrillaSelEtiquetasFiltro`, y
  el/los `ONPINTARCELDA`/`FuncionesGrillas` de la columna de etiquetas del Kanban (comentarios
  `ba-mistareas-etiquetas-kanban`). Estructura del modal `#modal-etiquetas`/`#SELECTOR_COLOR_ETIQUETA`
  (control nuevo: ícono de paleta + popover) vía tools MCP `crear_control`/`modificar_control`.
- **Tools MCP**: `modificar_control` (selector de color), `crear_evento_control`/edición directa de
  `eventos/170421183-FORM_SCRIPTS.js` para el código ya existente, `compilar_y_previsualizar`
  obligatorio tras cualquier cambio de estructura.
- **Cambios de BD**: sin cambios de esquema. `PROC_INS_ETIQUETA_TAREAS` recibe `P_COLOR` como
  hexadecimal en vez de nombre de color, pero tanto `P_COLOR` como la columna real
  `ETIQUETAS_TAREAS.COLOR` ya son `VARCHAR(20)` (confirmado vía `RDB$PROCEDURE_PARAMETERS`/
  `RDB$RELATION_FIELDS`) — longitud suficiente para `#rrggbb`/`#rgb`, no se necesita ningún script
  en `db-scripts/`.
- **Dependencias nuevas**: ninguna (no se agrega webservice/browser/reporte nuevo; se reutiliza
  `PROC_INS_ETIQUETA_TAREAS` ya linkeado).
