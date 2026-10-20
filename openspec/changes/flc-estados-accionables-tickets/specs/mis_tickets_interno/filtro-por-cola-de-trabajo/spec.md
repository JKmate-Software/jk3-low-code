## Purpose

Permite que la lista interna de tickets reciba el criterio disparado desde cualquiera de los contadores del dashboard y muestre exactamente esos tickets, sin que el operador tenga que armar el filtro a mano.

## ADDED Requirements

### Requirement: Recepción del filtro de cola de trabajo
`abm/misTicketsInterno` SHALL aceptar un parámetro de entrada que indique cuál de las 7 colas de trabajo definidas en `dashboard_tickets_interno/colas-de-trabajo-tickets` se debe mostrar, y SHALL filtrar la grilla de tickets usando el mismo criterio (último `COD_RESULTADO_RECLAMO`, último `COD_ESTADO_RECLAMO`, o condición temporal sobre `FECHA_ORDEN`) con el que el dashboard calculó ese contador.

#### Scenario: Lista llega filtrada por "Para enviar presupuesto"
- **WHEN** se navega a `abm/misTicketsInterno` con el filtro de cola de trabajo "Para enviar presupuesto"
- **THEN** la grilla muestra únicamente los reclamos cuyo último hito tiene `COD_RESULTADO_RECLAMO` = `PARA ENVIAR PRESUPUESTO`, y ningún reclamo con otro resultado

#### Scenario: Acceso directo sin filtro
- **WHEN** se abre `abm/misTicketsInterno` sin ningún filtro de cola de trabajo
- **THEN** la grilla se comporta igual que hoy (sin el filtro nuevo aplicado)
