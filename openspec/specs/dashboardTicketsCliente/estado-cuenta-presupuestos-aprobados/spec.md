# dashboardTicketsCliente / estado-cuenta-presupuestos-aprobados Specification

## Purpose

Suma al panel de estadísticas del dashboard del cliente una card con la cantidad de presupuestos
aprobados, para que el cliente tenga visibilidad rápida de ese dato sin entrar al detalle de
presupuestos.

## Requirements

### Requirement: Card "Presupuestos aprobados" en el bloque de estadísticas
El bloque de estadísticas (`CONTROL_FORM_1704212`, "ESTADISTICAS") del formulario
`dashboardTicketsCliente` SHALL mostrar una quinta card "Presupuestos aprobados" con el valor
devuelto por el webservice `getDashTicketsResumen`.

#### Scenario: carga del dashboard
- **WHEN** el formulario ejecuta `FORM_ONLOAD` y `getDashTicketsResumen` responde
- **THEN** la card "Presupuestos aprobados" muestra el valor del nuevo campo de salida del
  procedimiento `PROC_GET_DASH_TICKETS_RESUMEN`

### Requirement: El procedimiento expone la cantidad de presupuestos aprobados
`PROC_GET_DASH_TICKETS_RESUMEN` SHALL devolver un campo de salida adicional con la cantidad de
presupuestos aprobados del cliente (`P_COD_CLIENTE`), sin alterar el nombre ni el tipo de ninguno de
los campos de salida existentes (`TICKETS_ABIERTOS`, `TICKETS_ABIERTOS_EN_PROGRESO`,
`TICKETS_CERRADOS_ANIO`, `TOTAL_PENDIENTE_FACTURAS`, `PRESUPUESTOS_PENDIENTES`).

#### Scenario: cliente con presupuestos aprobados
- **WHEN** se invoca `PROC_GET_DASH_TICKETS_RESUMEN` con un `P_COD_CLIENTE` que tiene presupuestos
  aprobados
- **THEN** el resultado incluye el nuevo campo con la cantidad correcta, y los campos existentes se
  mantienen sin cambios de nombre ni de tipo
