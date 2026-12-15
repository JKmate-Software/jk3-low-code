# mis_tickets_interno/columna-proxima-accion-estado Specification

## Purpose

Unifica las columnas ACCION y ESTADO de la grilla de `abm/misTicketsInterno` en una sola columna
"Próxima acción · Estado", y estandariza cómo se muestran los valores vacíos en toda la grilla.

## Requirements

### Requirement: Columna única "Próxima acción · Estado"
`GRID_MISTICKETS` SHALL mostrar una sola columna, reusando `CONTROL_GRID_17042216_14`, con un badge
de la acción (`RESULTADOS_RECLAMOS.DESCRIPCION`) arriba, coloreado según la bandeja de trabajo a la
que pertenece (ver `mis_tickets_interno/bandejas-de-trabajo`), y el estado
(`ESTADOS_RECLAMOS.ESTADO`) en texto chico gris debajo. La columna `ESTADO` separada
(`CONTROL_GRID_17042216_5`) SHALL eliminarse.

#### Scenario: Render de una fila con resultado PARA AGENDAR
- **WHEN** se renderiza una fila cuyo último resultado es `COD_RESULTADO_RECLAMO = 12` (PARA
  AGENDAR, bajo el estado EN TRÁMITE)
- **THEN** la columna muestra el badge "Para agendar" coloreado como la card "Para agendar", y
  debajo, en texto chico gris, "En trámite"

#### Scenario: La columna ESTADO ya no existe como columna separada
- **WHEN** se inspecciona `GRID_MISTICKETS` después de este change
- **THEN** no hay ninguna columna titulada "ESTADO" aparte de la columna "Próxima acción · Estado"

### Requirement: Valores vacíos en gris, excepto Responsable
Toda columna de `GRID_MISTICKETS` que hoy muestra "SIN ASIGNAR" en azul para un valor vacío SHALL
mostrar en su lugar "—" en gris. La columna Responsable, cuando está vacía, SHALL mostrar "Sin
responsable" en rojo en vez de "—".

#### Scenario: Prioridad vacía se muestra como guion gris
- **WHEN** un ticket no tiene prioridad asignada
- **THEN** la columna Prioridad muestra "—" en gris, no "SIN ASIGNAR" en azul

#### Scenario: Responsable vacío se muestra distinto del resto
- **WHEN** un ticket no tiene responsable asignado
- **THEN** la columna Responsable muestra "Sin responsable" en rojo, no "—" ni "SIN ASIGNAR"
