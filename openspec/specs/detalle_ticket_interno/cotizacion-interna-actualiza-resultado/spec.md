# detalle_ticket_interno/cotizacion-interna-actualiza-resultado Specification

## Purpose

Asegura que enviar una cotización interna desde `abm/detalleTicketInterno` mueva automáticamente el
ticket al resultado "próxima acción" correcto, en vez de dejarlo en el resultado que ya tenía.

## Requirements

### Requirement: Cotización interna sin resultado explícito actualiza el ticket a PARA ENVIAR PRESUPUESTO
`PROC_INS_MEN_TICKET_PORTAL`, cuando se invoca con `P_ES_COTIZACION_INTERNA = 1` y
`P_NUEVO_COD_RESULTADO_RECLAMO` viene `NULL`, SHALL resolver el nuevo `COD_RESULTADO_RECLAMO` desde la
macro `COLENVPRES` de `CONFIGURACION_GENERAL` y aplicarlo como el nuevo resultado del ticket (inserta
la fila correspondiente en `DET_RECLAMOS_CLIENTES`), en vez de arrastrar el resultado anterior del
ticket sin cambios.

#### Scenario: Enviar una cotización interna desde un ticket "Para revisar"
- **WHEN** `enviarCotizacionInterna()` llama a `PROC_INS_MEN_TICKET_PORTAL` con
  `P_ES_COTIZACION_INTERNA = 1` sin `P_NUEVO_COD_RESULTADO_RECLAMO` para un ticket cuyo último
  resultado es `COD_RESULTADO_RECLAMO = 11` (PARA REVISAR)
- **THEN** el ticket queda con el resultado configurado en la macro `COLENVPRES` (hoy `13`, PARA
  ENVIAR PRESUPUESTO), visible como tal en `abm/misTicketsInterno` (bandeja "Para presupuestar")

### Requirement: Un resultado explícito sigue ganando sobre la resolución automática
Si el llamador de `PROC_INS_MEN_TICKET_PORTAL` pasa `P_NUEVO_COD_RESULTADO_RECLAMO` explícito junto con
`P_ES_COTIZACION_INTERNA = 1`, ese valor explícito SHALL aplicarse tal cual — la resolución automática
por macro `COLENVPRES` SHALL activarse únicamente cuando `P_NUEVO_COD_RESULTADO_RECLAMO` es `NULL`.

#### Scenario: Resultado explícito no se pisa
- **WHEN** se llama a `PROC_INS_MEN_TICKET_PORTAL` con `P_ES_COTIZACION_INTERNA = 1` y
  `P_NUEVO_COD_RESULTADO_RECLAMO = 14` (EN GESTIÓN)
- **THEN** el ticket queda con resultado `14`, no con el valor de la macro `COLENVPRES`

### Requirement: Las ramas sin cotización interna no cambian
Cualquier llamada a `PROC_INS_MEN_TICKET_PORTAL` con `P_ES_COTIZACION_INTERNA` distinto de `1` (cambio
de prioridad, cambio de tipo de sistema, reasignación de usuario destino, mensajes generales del
ticket) SHALL conservar el comportamiento actual: si no se pasa `P_NUEVO_COD_RESULTADO_RECLAMO`, el
resultado del ticket no cambia.

#### Scenario: Cambiar la prioridad no dispara la resolución automática
- **WHEN** se llama a `PROC_INS_MEN_TICKET_PORTAL` con `P_NUEVA_PRIORIDAD` cargado y
  `P_ES_COTIZACION_INTERNA` en `0` o `NULL`
- **THEN** el resultado del ticket permanece sin cambios
