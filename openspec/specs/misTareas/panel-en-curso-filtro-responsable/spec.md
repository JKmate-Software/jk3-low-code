# panel-en-curso-filtro-responsable Specification

## Purpose

Garantiza que el panel "En curso" del tablero `abm/misTareas` respete el filtro "Desarrollador
Responsable" del panel de filtros administrador, igual que ya respeta el filtro "Desarrollador". El
panel "En curso" es la columna kanban `EN_CURSO` (`#EN_CURSO` /
`.kanban-list[data-status="EN_CURSO"]`) — **no** el SELGRID `grillaAsigActivas` (panel "reemplazo"
del modal `modal-iniciar`, sin relación con este tablero; ver design.md - Context, corrección de
alcance de la tercera iteración).

## Requirements

### Requirement: Panel "En curso" filtrado por Desarrollador Responsable
Cuando el control `CONTROL_FORM_17042369` ("Desarrollador responsable") tiene un valor seleccionado
(`codDesarrolladorRespFiltro` definido), el sistema SHALL mostrar en el panel "En curso" (la columna
kanban `EN_CURSO`) únicamente las entradas cuya tarea asociada (`ASIGNACION_JK3`) tiene
`COD_DESARROLLADOR_RESP` igual al valor filtrado. El filtrado se resuelve en JS, sin modificar
`GET_ACTUAL_HORARIOS_DES`: se intersectan las entradas devueltas por `GET_ACTUAL_HORARIOS_DES`
contra los `COD_ASIGNACION_JK3` presentes en la respuesta de `GET_ASIGNACION_DESARROLLADORES`
(invocada con `IN_COD_DESARROLLADOR_RESP` = `codDesarrolladorRespFiltro`), que ya filtra por
responsable, antes de que ese subconjunto alimente `mapaActivas`/el push de descansos a
`listaGeneral` que arma las tarjetas de la columna.

#### Scenario: Admin filtra solo por Desarrollador Responsable
- **WHEN** un usuario administrador selecciona `CONTROL_FORM_17042369` = 1008410 (FLEHMANN) sin
  seleccionar `CONTROL_FORM_17042370` ("Desarrollador") y el tablero se recarga
- **THEN** la columna kanban "EN CURSO" muestra únicamente las tarjetas cuya tarea tiene
  `COD_DESARROLLADOR_RESP = 1008410`, excluyendo las "en curso" de cualquier otro desarrollador
  (ej. OCAMPOA 1117419, RGOMEZ 100203)

### Requirement: Filtro "Desarrollador" del panel "En curso" sin cambios
El sistema SHALL mantener el comportamiento actual del filtro "Desarrollador"
(`CONTROL_FORM_17042370` / `codDesarrolladorFiltro`) sobre el panel "En curso": cuando está
seteado, `GET_ACTUAL_HORARIOS_DES` sigue filtrando por `COD_DESARROLLADOR` como hoy.

#### Scenario: Admin filtra solo por Desarrollador
- **WHEN** un usuario administrador selecciona `CONTROL_FORM_17042370` ("Desarrollador") sin
  seleccionar `CONTROL_FORM_17042369` ("Desarrollador responsable") y el tablero se recarga
- **THEN** el panel "En curso" sigue mostrando únicamente la entrada activa del desarrollador
  seleccionado, igual que antes de este cambio

### Requirement: Panel "En curso" sin filtro de desarrollador
Cuando ni `codDesarrolladorFiltro` ni `codDesarrolladorRespFiltro` tienen valor, el sistema SHALL
mostrar en el panel "En curso" todas las entradas activas, sin restricción por desarrollador.

#### Scenario: Admin sin ningún filtro de desarrollador aplicado
- **WHEN** un usuario administrador no tiene seleccionado ni "Desarrollador" ni "Desarrollador
  responsable" y el tablero se recarga
- **THEN** el panel "En curso" muestra las entradas activas de todos los desarrolladores, igual que
  antes de este cambio

### Requirement: Ambos filtros de desarrollador aplicados simultáneamente
Cuando tanto `codDesarrolladorFiltro` como `codDesarrolladorRespFiltro` tienen valor, el sistema
SHALL mostrar en el panel "En curso" únicamente las entradas que cumplen ambas condiciones a la vez
(intersección: `HORARIOS_DESARROLLADORES.COD_DESARROLLADOR` igual al primero Y
`ASIGNACION_JK3.COD_DESARROLLADOR_RESP` igual al segundo). Se logra combinando el filtro server-side
existente de `GET_ACTUAL_HORARIOS_DES` (parámetro `COD_DESARROLLADOR`, sin cambios) con la
intersección en JS contra `GET_ASIGNACION_DESARROLLADORES` (invocada con ambos
`IN_COD_DESARROLLADOR` e `IN_COD_DESARROLLADOR_RESP`), que es la que efectivamente filtra por
responsable.

#### Scenario: Admin filtra por Desarrollador y Desarrollador Responsable a la vez
- **WHEN** un usuario administrador selecciona `CONTROL_FORM_17042370` = 170421 (BAUTISTAR) y
  `CONTROL_FORM_17042369` = 1008410 (FLEHMANN) y el tablero se recarga
- **THEN** el panel "En curso" muestra únicamente las entradas donde BAUTISTAR está físicamente
  trabajando en una tarea cuyo responsable es FLEHMANN; si ninguna entrada cumple ambas condiciones,
  el panel queda vacío sin mostrar error
