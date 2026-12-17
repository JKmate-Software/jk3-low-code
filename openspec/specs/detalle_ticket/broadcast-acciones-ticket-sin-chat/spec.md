# detalle_ticket / broadcast-acciones-ticket-sin-chat Specification

## Purpose

Define cómo `abm/detalleTicket` (vista cliente) reacciona en vivo, sin recargar la página, a
acciones sobre el ticket disparadas desde `abm/detalleTicketInterno` que hoy solo refrescan
localmente para quien las hizo, usando el mismo canal de broadcast genérico por `tipo` que
`detalle_ticket_interno/broadcast-acciones-ticket-sin-chat`.

## Requirements

### Requirement: Suscripción al canal genérico, solo tipos aplicables a la vista cliente
`abm/detalleTicket` SHALL suscribirse, en el `onLoad`, por `ControlesChat.ReSend` al mismo canal
`onTicketActualizadoRecibido_<codReclamo>` que usa `abm/detalleTicketInterno`. Como esta vista no
tiene panel de tareas vinculadas ni de cotizaciones internas, SHALL ignorar `TAREA` por completo
(no hay nada que refrescar), pero SHALL despachar el resto de los tipos:
- `INFO` → `recargarInfoTicket()` y `recargarMensajes()` (un cambio de `ESTADO`/Accion inserta un
  hito "Estado cambiado de X a Y" en el historial, que `recargarMensajes()` trae)
- `COTIZACION_INTERNA` → `recargarInfoTicket()` y `recargarMensajes()`, sin refrescar el panel de
  cotizaciones internas (no le aplica a esta vista) — cargar una cotización interna puede reasignar
  el ticket a otro usuario, visible en "Asignado a" también del lado cliente, e inserta un hito
- `PRESUPUESTO` → `recargarPresupuesto()`, `recargarInfoTicket()` y `recargarMensajes()`
  (asociar/editar un presupuesto puede cambiar el `ESTADO` del ticket, insertando un hito)
- `AGENDA` → `recargarInformacionAgenda()`, `recargarInfoTicket()` y `recargarMensajes()` (agendar
  puede cambiar el `ESTADO` del ticket, insertando un hito)

Un mensaje con `desde` igual a la identidad propia (`"C" + COD_CLIENTE`) SHALL ignorarse, con el
mismo criterio que ya aplica al canal de chat.

#### Scenario: Un admin edita la información del ticket
- **WHEN** el cliente tiene `abm/detalleTicket` abierto sobre el ticket `N` y un admin edita la
  información del ticket desde `detalleTicketInterno`
- **THEN** la sesión del cliente ejecuta `recargarInfoTicket()` y `recargarMensajes()`, sin recargar
  la página

#### Scenario: Un admin asocia o edita un presupuesto
- **WHEN** el cliente tiene el ticket `N` abierto y un admin asocia o edita un presupuesto
- **THEN** la sesión del cliente ejecuta `recargarPresupuesto()`, `recargarInfoTicket()` y
  `recargarMensajes()`, sin recargar la página

#### Scenario: Un admin agenda un usuario
- **WHEN** el cliente tiene el ticket `N` abierto y un admin agenda un usuario sobre ese ticket
- **THEN** la sesión del cliente ejecuta `recargarInformacionAgenda()`, `recargarInfoTicket()` y
  `recargarMensajes()`, sin recargar la página

#### Scenario: Un admin carga una cotización interna
- **WHEN** el cliente tiene el ticket `N` abierto y un admin da de alta una cotización interna
- **THEN** la sesión del cliente ejecuta `recargarInfoTicket()` y `recargarMensajes()`, sin recargar
  la página y sin intentar refrescar ningún panel de cotizaciones internas (no existe en esta vista)

#### Scenario: Broadcast de tipo no aplicable a esta vista
- **WHEN** llega un broadcast con `tipo: TAREA` sobre el ticket abierto
- **THEN** `abm/detalleTicket` no ejecuta ningún recargador para ese mensaje (no tiene panel
  correspondiente)
