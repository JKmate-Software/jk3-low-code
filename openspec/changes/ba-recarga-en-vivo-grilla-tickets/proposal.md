**Tarea JKmate:** #7153 -- Recarga en vivo de grillas de tickets (misTicketsInterno/misTickets) ante cambios

## Why

En `abm/misTicketsInterno` la grilla de tickets (y sus stat cards) no se actualiza sola cuando otro
usuario modifica un ticket (cambio de estado, agenda, creación de una tarea asociada) desde
`detalleTicket`, `detalleTicketInterno` o `emisionReclamo` -- hoy hace falta un F5 para verlo. Se
necesita un aviso en vivo muy genérico ("algo cambió, recargate") que dispare esa recarga sin
depender del mecanismo de campanita (`NOTIF_MENSAJE_TICKET`), que está pensado para un destinatario
puntual, no para "todos los que tienen la grilla abierta en este momento".

## What Changes

- Nuevo canal de broadcast genérico vía `ControlesChat.Send("", ...)` (destino `""` = todos los
  conectados, mismo mecanismo ya usado por el indicador "escribiendo" del chat en vivo de
  `detalleTicket`/`detalleTicketInterno`), con un evento fijo (no scopeado por ticket) que transporta
  únicamente `{ codReclamo, codCliente }` -- sin persistir nada en base y sin mostrar ningún aviso
  visible al usuario que lo recibe.
- `detalleTicket` y `detalleTicketInterno` emiten ese aviso ante cualquier cambio que afecte
  visualmente a la grilla (cambio de estado, agenda u otro campo relevante) -- no instrumentado campo
  por campo, un disparo genérico alcanza. Un mensaje/comentario simple que no cambia nada visible no
  dispara nada.
- `emisionReclamo` emite el mismo aviso al crear una tarea (asignación) asociada a un ticket.
- `misTicketsInterno` escucha ese canal y, al recibirlo, recarga sus stat cards y su grilla
  (`GRID_MISTICKETS`) respetando los filtros/búsqueda ya aplicados (`filtrosActivos` en memoria, sin
  resetear nada), para cualquier usuario interno conectado (no solo asignados al ticket).
- `misTickets` (vista cliente) escucha el mismo canal y recarga su grilla solo si el ticket
  modificado (`codCliente` del aviso) coincide con el cliente logueado en esa sesión.

## Capabilities

### New Capabilities
- `detalle_ticket/aviso-recarga-grilla-tickets`: emitir el broadcast genérico de "ticket modificado"
  ante cambios visibles de estado/agenda, sin persistencia ni aviso visible.
- `detalle_ticket_interno/aviso-recarga-grilla-tickets`: ídem, del lado interno.
- `emisionreclamo/aviso-recarga-grilla-tickets`: emitir el mismo aviso al crear una tarea asociada a
  un ticket.
- `misTicketsInterno/recarga-en-vivo-grilla-tickets`: recargar stat cards y grilla al recibir el
  aviso, preservando filtros/búsqueda vigentes, para todo usuario interno conectado.
- `misTickets/recarga-en-vivo-grilla-tickets`: recargar la grilla al recibir el aviso, solo si el
  ticket pertenece al cliente logueado.

### Modified Capabilities
(ninguna -- no se cambia el comportamiento de ningún requisito ya documentado, solo se agrega
comportamiento nuevo en los 5 formularios de arriba)

## Impact

- **Código/formulario afectado:**
  - `JK3-ADA/Forms/170421168-detalleTicket/` -- `eventos/170421168-FORM_SCRIPTS.js` (nueva función de
    emisión) + puntos de cambio de estado/agenda ya existentes (editar `.js` de eventos ya
    existentes, sin tocar `form.json`).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` -- ídem, `eventos/170421176-FORM_SCRIPTS.js` +
    puntos de cambio de estado/agenda.
  - `JK3-ADA/Forms/170421171-emisionreclamo/` -- `eventos/170421171-FORM_SCRIPTS.js` + handler de
    creación de tarea.
  - `JK3-ADA/Forms/170421179-misTicketsInterno/` -- `eventos/170421179-FORM_ONLOAD.js` (nuevo
    `ControlesChat.ReSend`) + `eventos/170421179-FORM_SCRIPTS.js` (reusa `cargarConteoBandejas`,
    `cargarConteoMisPendientes`, `cargarTickets(filtrosActivos)` ya existentes).
  - `JK3-ADA/Forms/170421172-misTickets/` -- `eventos/170421172-FORM_ONLOAD.js` (nuevo
    `ControlesChat.ReSend`) + `eventos/170421172-FORM_SCRIPTS.js` (reusa `cargarTickets()` ya
    existente).
- **Tools MCP:** ninguna -- no se crean/modifican controles, columnas de grilla ni eventos nuevos (el
  disparo se agrega dentro de eventos `FORM_SCRIPTS`/`FORM_ONLOAD` ya existentes en los 5
  formularios); todo el trabajo es edición directa de `.js` de eventos ya existentes.
- **Cambios de BD:** sin cambios de esquema -- no se persiste nada en `NOTIF_MENSAJE_TICKET` ni se
  crea ningún procedure nuevo, es solo un broadcast por `ControlesChat` (SignalR) ya existente.
- **Dependencias nuevas a declarar:** ninguna -- `ControlesChat` ya está disponible/declarado en los
  5 formularios (ya usado por el mecanismo de campanita/chat en vivo).
