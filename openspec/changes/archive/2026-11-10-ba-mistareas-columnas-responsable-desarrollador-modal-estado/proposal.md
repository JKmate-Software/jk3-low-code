**Tarea JKmate:** #6566 -- misTareas: agregar columnas Responsable y Desarrollador en modal de vista previa de estado

## Why

El modal de vista previa de una columna del tablero (`GRID_TAREAS_COLUMNA`, abierto con el botón
`icon-eye` del header de cada columna del Kanban de `abm/misTareas`) no muestra quién es el
Responsable ni el Desarrollador de cada tarea listada, obligando a abrir el detalle de cada una para
saberlo.

## What Changes

- Agregar columna "Responsable" a `GRID_TAREAS_COLUMNA`, entre "Avance y horas" y "Empresa", con
  avatar circular (iniciales + color de perfil) y nombre a la derecha. Visible siempre, para
  cualquier usuario.
- Agregar columna "Desarrollador" a `GRID_TAREAS_COLUMNA`, inmediatamente después de "Responsable",
  con el mismo estilo de avatar + nombre. Visible únicamente cuando `_usuario.ES_ADMIN === 1` y el
  tablero está sin filtro de desarrollador puntual (`codDesarrolladorFiltro === undefined`) --mismo
  criterio ya usado para el avatar de desarrollador en la card del tablero (`construirTarea`,
  `eventos/170421183-FORM_SCRIPTS.js`).
- Agregar el campo de salida `COLOR_PERFIL_JK_RESP` al stored procedure
  `GET_ASIGNACION_DESARROLLADORES`, necesario para pintar el avatar de Responsable con su color de
  perfil (hoy el procedure expone `DESARROLLADOR_RESP` como nombre, pero ningún color asociado). Es
  una columna nueva agregada al final del `RETURNS`, no rompe ningún consumidor existente.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/modal-detalle-columna-tablero`: el requirement que define qué campos incluye
  `GRID_TAREAS_COLUMNA` por cada tarea pasa a incluir también Responsable y Desarrollador (este
  último condicional a admin + sin filtro de desarrollador).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/`
  - `eventos/170421183-FORM_SCRIPTS.js`, función `abrirModalTareasColumna` (agregar los campos
    `RESPONSABLE`/avatar y `DESARROLLADOR`/avatar a las filas que arma antes de
    `llenarGrillaConPost('GRID_TAREAS_COLUMNA', ...)`), reutilizando `getIniciales()` ya existente.
  - Grilla `GRID_TAREAS_COLUMNA` (control `CONTROL_GRID_170772632_*`): dos columnas nuevas
    (`RESPONSABLE`, `DESARROLLADOR`) insertadas entre `AVANCE_HORAS` (POSICION 4) y `EMPRESA`
    (POSICION 5).
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` (x2, sobre `GRID_TAREAS_COLUMNA`)
  seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: sí -- alterar el stored procedure `GET_ASIGNACION_DESARROLLADORES` para agregar
  el campo de salida `COLOR_PERFIL_JK_RESP` (join ya existente con `DESARROLLADORES DR` por
  `COD_DESARROLLADOR_RESP`, solo falta seleccionar `DR.COLOR_PERFIL_JK`). Ver
  `db-scripts/misTareas/pendientes/`.
- **Dependencias nuevas**: ninguna (no se linkea ningún webservice/browser/reporte nuevo).
- **Consumidores de `GET_ASIGNACION_DESARROLLADORES`** (vía `JKMT_DONDE_SE_USA`), todos con riesgo
  **BAJO** (solo se agrega una columna de salida, ninguno pierde ni cambia un campo existente):
  - `abm/agendaEventoTickets` (`FORM_SCRIPTS`)
  - `abm/control_horarios_desarrolladores` (`FORM_SCRIPTS`)
  - `abm/detalleTicketInterno` (`FORM_ONLOAD`)
  - `abm/misTareas` (`FORM_ONLOAD`, `FORM_SCRIPTS`) -- es el propio formulario de este change
