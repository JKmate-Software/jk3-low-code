**Tarea JKmate:** #6553 -- Mejoras UI tablero abm/misTareas: contador redondo, icono ver y modal con grilla de detalle

## Why

En el tablero del formulario `abm/misTareas`, cada columna de estado (POR INICIAR, INICIADA,
REABIERTO, EN_CURSO, FINALIZA DESARROLLO, FINALIZADA) solo muestra un contador rectangular
(`badge badge-count`) en el header. No hay forma de ver el listado completo de tareas de una
columna sin scrollear las tarjetas una por una dentro del `kanban-list` de esa columna, lo que
dificulta tener una vista rápida de todo lo que hay en un estado puntual.

## What Changes

- Cambiar el contador de cada columna del tablero (`badge badge-count`, actualmente rectangular)
  por un indicador redondo.
- Agregar un botón con icono "eye" en el header de cada columna del tablero.
- Al presionar ese botón, abrir una modal (reutilizando el mismo patrón de `modal-archivados` /
  `GRID_ARCHIVADOS`) con una grilla que lista únicamente las tareas de ESE estado/columna.
- Desde esa grilla, permitir abrir el detalle completo de una tarea reutilizando la función ya
  existente `verDetalleTarea(codAsignacion)` (mismo mecanismo ya usado por `ver-detalle-archivados`).

## Capabilities

### New Capabilities
- `misTareas/modal-detalle-columna-tablero`: indicador redondo de cantidad por columna del
  tablero, botón "eye" en el header de cada columna, y modal con grilla de detalle de las tareas
  de esa columna puntual, con acceso al detalle completo de cada tarea.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de capabilities ya especificadas, como
`carga-progresiva-tablero-kanban` o `ver-detalle-archivados`; esta capability nueva los consume
como dependencia de implementación, sin cambiar sus requirements)

## Impact

- **Código/formulario afectado**: `abm/misTareas` (carpeta `170421183-misTareas`).
  - `CONTROL_FORM_17042365` (HTMLBOX "#board", `form.json`): template estático de las 6 columnas
    del tablero — contiene el `<span class="badge badge-count">` y el `card-header` de cada
    columna a modificar.
  - `eventos/170421183-FORM_SCRIPTS.js`: lógica de `actualizarContadores()` (actualiza
    `.badge-count` por columna a partir de `window.kanbanPaginacion` + tarjetas activas en el
    DOM), y los helpers ya existentes de `modal-archivados` (`GRID_ARCHIVADOS`,
    `FuncionesGrillas.llenarGrillaConPost`, `verDetalleTarea(codAsignacion)`) que esta capability
    reutiliza en vez de reimplementar.
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `CONTROL_FORM_17042365`
  (propiedad `TEXTO`, para el indicador redondo y el botón eye por columna); `crear_control` para
  la modal nueva + su `SELGRID` (siguiendo el patrón de `modal-archivados`/`GRID_ARCHIVADOS`);
  `crear_evento_control` para el click del botón eye de cada columna; `compilar_y_previsualizar`
  al final de la tanda de cambios.
- **Cambios de BD**: sin cambios de esquema — la grilla de la modal se completa client-side desde
  los datos ya cargados del tablero (`window.kanbanPaginacion` / `window.tareasMap`), sin un
  webservice nuevo.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — no se agrega ningún
  webservice/browser/reporte nuevo.
