**Tarea JKmate:** #6614 -- Ajustes CSS en grilla de #modal-tareas-columna (misTareas): wrap de nombre y orden de busqueda/cantidad

## Why

En `GRID_TAREAS_COLUMNA` (modal `#modal-tareas-columna` de `abm/misTareas`), el nombre de la tarea
se corta/scrollea en una sola línea en vez de ajustarse por palabra, y la barra superior de
DataTables (buscador + selector de cantidad de registros) no tiene el orden esperado por el equipo.
Son dos defectos de presentación puntuales sobre una grilla ya existente.

## What Changes

- La columna "Nombre" (`NOMBRE_ASIGNACION`, `CONTROL_GRID_170772632_2`) hace salto de línea por
  palabra completa cuando el texto no entra en una línea. El texto SHALL mostrarse siempre completo,
  sin truncar con elipsis ("...") bajo ningún concepto; si hace falta, la fila crece más de lo que
  ocupa hoy. Si una palabra individual no entra ni partiéndola, se prioriza el scroll horizontal de
  la grilla antes que recortarla.
- La columna "Empresa" (`EMPRESA`/`RAZON_SOCIAL`, `CONTROL_GRID_170772632_5`) recibe el mismo
  tratamiento de wrap/nunca-truncar que "Nombre", para razones sociales largas.
- Las columnas "Responsable" y "Desarrollador" (avatar + nombre, `avatarConNombre` en
  `FORM_SCRIPTS.js`) dejan de mostrar el nombre en texto junto al avatar — solo se ve el círculo con
  las iniciales, y el nombre completo aparece como tooltip nativo (`title`) al pasar el cursor.
  Aplica a ambas columnas por igual (no solo cuando se ve "Desarrollador" en vista admin).
- La barra superior de `GRID_TAREAS_COLUMNA` (`dataTables_wrapper`/`dataTables_filter`/
  `dataTables_length`) se reordena con CSS para que el buscador quede a la izquierda y el selector
  "mostrar N registros" quede a la derecha.
- El ancho de la columna "Nombre" (y "Empresa") se fija con `!important` en `thead` y `tbody` para
  evitar un bug de DataTables: al reabrir el mismo modal de columna, `columns.adjust()` recalculaba
  un ancho mucho más angosto que en la primera apertura.
- Todos los cambios son exclusivos de `GRID_TAREAS_COLUMNA`; no afectan `GRID_ARCHIVADOS` ni otras
  grillas del formulario.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/modal-detalle-columna-tablero`: se agrega un requisito de presentación sobre
  `GRID_TAREAS_COLUMNA` (wrap por palabra de `NOMBRE_ASIGNACION` y `EMPRESA` sin truncar nunca el
  texto, avatar-sin-nombre + tooltip en `RESPONSABLE`/`DESARROLLADOR`, orden buscador-izquierda/
  cantidad-derecha en la barra de DataTables, y ancho de columna estable entre reaperturas). No
  cambia el comportamiento funcional ya cubierto (qué tareas lista, qué pasa al hacer click), solo
  su presentación visual.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421183-misTareas` (`abm/misTareas`), modal
  `#modal-tareas-columna`, grilla `GRID_TAREAS_COLUMNA` (`COD_PROCESO_SISTEMA_CONTROL 170772632`):
  columnas `NOMBRE_ASIGNACION`/`CONTROL_GRID_170772632_2`, `EMPRESA`/`CONTROL_GRID_170772632_5`
  (`RESPONSIVE col-md-2`, sin cambios de ancho de columna Low-Code — el ancho real en pantalla se
  fija por CSS), y las celdas `RESPONSABLE`/`DESARROLLADOR` (`avatarConNombre` en
  `FORM_SCRIPTS.js`).
- **Tools MCP**: CSS propio del formulario (`CSS_AJUSTES_MISTAREAS`, control 170772588) para el wrap
  de "Nombre"/"Empresa", el ancho estable entre reaperturas, y el reordenamiento del
  `dataTables_wrapper`; edición directa de `170421183-FORM_SCRIPTS.js` (evento ya existente) para el
  wrapper `<div>` de las celdas con wrap y para `avatarConNombre` (avatar + tooltip). Después de
  cualquier cambio estructural, `compilar_y_previsualizar` antes de verificar.
- **Base de datos**: sin cambios de esquema (ajuste puramente de presentación/CSS/JS de cliente).
- **Dependencias nuevas**: ninguna.
