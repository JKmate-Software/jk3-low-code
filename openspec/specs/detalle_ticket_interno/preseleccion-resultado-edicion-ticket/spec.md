# preseleccion-resultado-edicion-ticket Specification

## Purpose

Define qué resultado/estado debe quedar preseleccionado en el combo `select-estado` al abrir el modal
de edición de un ticket, para que coincida con el resultado realmente vigente del ticket en vez de con
un valor adivinado por coincidencia numérica entre dos espacios de ID distintos.

## Requirements

### Requirement: El combo de estado precarga el resultado vigente real del ticket
En `abm/detalleTicketInterno`, al abrir el modal "Editar información" (`BTN_GUARDAR_INFO_CLICK`), el
control `select-estado` SHALL quedar preseleccionado con el
`COD_RESULTADO_RECLAMO` vigente del ticket (la última fila de `DET_RECLAMOS_CLIENTES`), identificado
por el mismo campo clave (`COD_RESULTADO_RECLAMO`) que usa el dataset del combo — nunca con el
`COD_ESTADO_RECLAMO` del estado del ticket, que pertenece a un espacio de ID distinto
(`ESTADOS_RECLAMOS`) y puede coincidir por casualidad numérica con un `COD_RESULTADO_RECLAMO`
completamente distinto.

#### Scenario: Resultado vigente coincide numéricamente con el estado del ticket
- **WHEN** el ticket tiene `COD_ESTADO_RECLAMO = 4` (estado "NUEVO") y su resultado vigente real es
  `COD_RESULTADO_RECLAMO = 11` ("PARA REVISAR", activo), y se abre el modal de edición
- **THEN** `select-estado` queda preseleccionado en `COD_RESULTADO_RECLAMO = 11` ("PARA REVISAR"), no
  en el resultado `4` ("INICIADO Y EN TRÁMITE")

#### Scenario: Guardar sin tocar el campo estado no cambia el resultado del ticket
- **WHEN** se abre el modal de edición, no se modifica el combo `select-estado`, y se guarda con
  `BTN_GUARDAR_INFO_CLICK`
- **THEN** `PROC_INS_MEN_TICKET_PORTAL` recibe `P_NUEVO_COD_RESULTADO_RECLAMO` igual al
  `COD_RESULTADO_RECLAMO` vigente del ticket, y no se genera ningún hito de cambio de estado

#### Scenario: El campo COD_ESTADO existente de PROC_GET_INFO_TICKET_PORTAL no cambia de significado
- **WHEN** cualquier otro consumidor de `PROC_GET_INFO_TICKET_PORTAL` (`abm/detalleTicket`,
  `abm/agendaEvento`, `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr`,
  `abm/emisioncomprobantev2`, `abm/pruebaAdjuntos`) lee el campo de salida `COD_ESTADO`
- **THEN** sigue recibiendo el `COD_ESTADO_RECLAMO` (tabla `ESTADOS_RECLAMOS`), igual que antes de
  este change
