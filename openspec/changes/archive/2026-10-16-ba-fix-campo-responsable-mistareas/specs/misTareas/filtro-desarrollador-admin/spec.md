## ADDED Requirements

### Requirement: Filtro "Desarrollador responsable" es consistente en todo el tablero
Cuando el control `CONTROL_FORM_17042369` ("Desarrollador responsable") tiene un valor seleccionado
(`codDesarrolladorRespFiltro` definido), el sistema SHALL mostrar en el Kanban principal (todas las
columnas, alimentadas por `GET_ASIGNACION_DESARROLLADORES` con `IN_COD_DESARROLLADOR_RESP` igual al
valor filtrado) únicamente las tareas cuyo `COD_DESARROLLADOR_RESP` coincide con ese valor -- con el
mismo criterio que ya aplica el panel "En curso" (ver `panel-en-curso-filtro-responsable`).

#### Scenario: El Kanban principal respeta el filtro de responsable igual que el panel En curso
- **WHEN** un administrador selecciona un valor en `CONTROL_FORM_17042369` y presiona "Buscar"
- **THEN** todas las columnas del Kanban principal SHALL mostrar únicamente tareas cuyo
  `COD_DESARROLLADOR_RESP` coincide con el valor filtrado, y el panel "En curso" SHALL mostrar el
  mismo subconjunto de tareas que el Kanban principal para ese filtro
