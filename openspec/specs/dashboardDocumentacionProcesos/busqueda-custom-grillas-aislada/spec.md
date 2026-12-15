# busqueda-custom-grillas-aislada Specification

## Purpose

Garantiza que la barra de búsqueda nativa de DataTables quede siempre oculta en ambas grillas del
dashboard y que cada input de búsqueda custom (`BUSCAR_PRIORIDAD_DASHD`,
`BUSCAR_CONSULTAR_DOC_DASHD`) filtre exclusivamente su propia grilla, sin importar el orden en que el
usuario navega entre las pestañas "Prioridad por tickets" y "Consultar documentación".

## Requirements

### Requirement: Barra nativa de DataTables oculta por defecto

Los contenedores nativos de búsqueda de DataTables (`DataTables_Table_0_filter` para
`GRID_PRIORIDAD_DOC_PROC`, `DataTables_Table_1_filter` para `GRID_CONSULTAR_DOC_PROC`) SHALL quedar
ocultos vía CSS (`display: none` o equivalente) aplicado desde `eventos/170771186-FORM_onLoad.js`,
sin depender de que el input custom los tape visualmente ni de que el usuario ya haya interactuado
con la grilla.

#### Scenario: Carga inicial del formulario
- **WHEN** el formulario `abm/dashboardDocumentacionProcesos` termina de cargar la pestaña "Prioridad
  por tickets"
- **THEN** `DataTables_Table_0_filter` no es visible en ningún momento, ni siquiera brevemente antes
  de que se complete el binding del input custom

#### Scenario: Primer ingreso a "Consultar documentación"
- **WHEN** el usuario cambia a la pestaña "Consultar documentación" y
  `cargarGrillaConsultarDocSiHaceFalta()` dispara la carga de `GRID_CONSULTAR_DOC_PROC`
- **THEN** `DataTables_Table_1_filter` no es visible en ningún momento, ni siquiera brevemente antes
  de que se complete el binding del input custom

### Requirement: Aislamiento del binding de búsqueda custom entre grillas

`BUSCAR_PRIORIDAD_DASHD` y `BUSCAR_CONSULTAR_DOC_DASHD` SHALL usar clases de binding distintas (no
compartir `.barraBusqueda`), y cada input SHALL re-bindearse explícitamente contra el `$filtroReal`
de su propia grilla después de cada ejecución de `moverBusqueda()`
(`Plantillas/Portal de Tickets/plantilla.js`), de forma que el binding de un input nunca quede
sobrescrito por el load de la otra grilla.

#### Scenario: BUSCAR_CONSULTAR_DOC_DASHD filtra solo su grilla
- **WHEN** el usuario escribe un término en `BUSCAR_CONSULTAR_DOC_DASHD`
- **THEN** solo se filtran las filas de `GRID_CONSULTAR_DOC_PROC`, y `GRID_PRIORIDAD_DOC_PROC`
  permanece sin filtrar

#### Scenario: BUSCAR_PRIORIDAD_DASHD sigue funcionando después de cargar la otra grilla
- **WHEN** el usuario entra a la pestaña "Consultar documentación" (disparando el load de
  `GRID_CONSULTAR_DOC_PROC` y una nueva corrida de `moverBusqueda()`) y luego vuelve a la pestaña
  "Prioridad por tickets" y escribe en `BUSCAR_PRIORIDAD_DASHD`
- **THEN** solo se filtran las filas de `GRID_PRIORIDAD_DOC_PROC`, sin que el binding haya quedado
  apuntando al filtro de `GRID_CONSULTAR_DOC_PROC`
