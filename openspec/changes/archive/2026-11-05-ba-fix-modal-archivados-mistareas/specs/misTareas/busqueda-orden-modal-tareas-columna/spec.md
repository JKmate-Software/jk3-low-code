## ADDED Requirements

### Requirement: Ocultar buscador nativo de DataTables en modal-tareas-columna
`#modal-tareas-columna` SHALL ocultar la barra de búsqueda nativa de DataTables (`dataTables_filter`)
de `GRID_TAREAS_COLUMNA`, dado que el filtrado real ya lo resuelve el input custom "Buscar"
existente y la barra nativa no tiene ningún efecto sobre los resultados.

#### Scenario: Barra nativa no visible
- **WHEN** el usuario abre `#modal-tareas-columna`
- **THEN** no se ve ningún `dataTables_filter` nativo de `GRID_TAREAS_COLUMNA`; solo es visible el
  input custom "Buscar" ya existente.

#### Scenario: Búsqueda custom sigue funcionando
- **WHEN** el usuario escribe un término en el input custom "Buscar" de `#modal-tareas-columna`
  tras ocultarse la barra nativa
- **THEN** `GRID_TAREAS_COLUMNA` filtra exactamente igual que antes de ocultar la barra nativa.

## MODIFIED Requirements

### Requirement: modal-archivados no se modifica
El mecanismo de orden de `#modal-archivados` (select `CONTROL_FORM_170422489` reconsultando
`GET_ASIGNACION_DESARROLLADORES` con `IN_ORDEN_DESC`) SHALL permanecer sin cambios tras este change.
El input de búsqueda (`CONTROL_FORM_170422488`), el tamaño del modal y su estilo visual quedan fuera
del alcance de este requisito: ver `misTareas/busqueda-modal-archivados` y
`misTareas/dimensionamiento-fijo-modales-tareas`.

#### Scenario: modal-archivados sigue ordenando por fecha
- **WHEN** el usuario cambia el select "Ordenar por" de `#modal-archivados`
- **THEN** `GRID_ARCHIVADOS` se recarga vía `recargarTareas()` con `IN_ORDEN_DESC`, exactamente
  igual que antes de este change.
