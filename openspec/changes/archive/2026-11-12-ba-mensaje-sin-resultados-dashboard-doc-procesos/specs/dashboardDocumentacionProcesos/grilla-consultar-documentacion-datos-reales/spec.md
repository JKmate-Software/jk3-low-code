## ADDED Requirements

### Requirement: Mensaje de sin resultados en GRID_CONSULTAR_DOC_PROC
Cuando `PROC_GET_DOC_PROCESOS_DASHD` (invocado desde `cargarGrillaConsultarDocSiHaceFalta` en
`eventos/170771186-FORM_onLoad.js`) devuelve 0 filas, `GRID_CONSULTAR_DOC_PROC` SHALL mostrar el texto
"No se encontraron procesos." dentro de un elemento acotado exclusivamente a esa grilla (selector
`$('#GRID_CONSULTAR_DOC_PROC')` o equivalente, nunca un selector global compartido con
`GRID_PRIORIDAD_DOC_PROC`). El mismo mensaje SHALL reaparecer cuando el usuario filtra con
`BUSCAR_CONSULTAR_DOC_DASHD` y el resultado filtrado queda en 0 filas, y SHALL desaparecer en cuanto
vuelva a haber al menos una fila (ya sea por recarga o por cambio del filtro).

#### Scenario: Carga diferida sin datos
- **WHEN** el usuario entra por primera vez a la vista "Consultar documentación" y
  `PROC_GET_DOC_PROCESOS_DASHD` devuelve 0 filas
- **THEN** `GRID_CONSULTAR_DOC_PROC` muestra "No se encontraron procesos." y no muestra ningún mensaje
  dentro de `GRID_PRIORIDAD_DOC_PROC`

#### Scenario: Carga diferida con datos
- **WHEN** `PROC_GET_DOC_PROCESOS_DASHD` devuelve al menos una fila
- **THEN** `GRID_CONSULTAR_DOC_PROC` no muestra ningún mensaje de sin resultados

#### Scenario: Filtro sin coincidencias
- **WHEN** el usuario escribe en `BUSCAR_CONSULTAR_DOC_DASHD` un texto que no matchea ninguna fila ya
  cargada
- **THEN** `GRID_CONSULTAR_DOC_PROC` muestra "No se encontraron procesos."

#### Scenario: Filtro con coincidencias tras estar vacío
- **WHEN** el usuario borra o ajusta el filtro de `BUSCAR_CONSULTAR_DOC_DASHD` y vuelve a haber al
  menos una fila visible
- **THEN** el mensaje de sin resultados de `GRID_CONSULTAR_DOC_PROC` desaparece

#### Scenario: Sin interferencia entre grillas
- **WHEN** `GRID_CONSULTAR_DOC_PROC` queda en 0 filas mientras `GRID_PRIORIDAD_DOC_PROC` tiene datos
  cargados y visibles
- **THEN** el mensaje de sin resultados aparece únicamente debajo de `GRID_CONSULTAR_DOC_PROC`, sin
  afectar la visualización de `GRID_PRIORIDAD_DOC_PROC`
