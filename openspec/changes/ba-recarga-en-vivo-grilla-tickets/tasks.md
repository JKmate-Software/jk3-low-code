## 1. Emisor: `abm/detalleTicket`

- [ ] 1.1 Agregar en `eventos/170421168-FORM_SCRIPTS.js` la función de emisión del broadcast
  genérico (evento fijo `onGrillaTicketsRecargar`, destino `""`, payload
  `{ codReclamo, codCliente }`, mismo try/catch silencioso que ya usan
  `chatTicketEnviarSilencioso`/`enviarNotificacionSocketSilenciosa` en este mismo archivo) y
  verificar que el archivo sigue siendo JS válido (sin romper funciones existentes).
- [ ] 1.2 Localizar el/los handler(es) de cambio de estado y de agenda del ticket en este formulario
  (edición directa de los `.js` de eventos ya existentes) e invocar ahí la función de 1.1, sin
  disparar nada en el envío de un mensaje/comentario simple de chat.
- [ ] 1.3 Verificar manualmente (dos sesiones, una con `misTicketsInterno` abierto): cambiar estado o
  agenda de un ticket desde `abm/detalleTicket` dispara el broadcast y NO inserta ninguna fila en
  `NOTIF_MENSAJE_TICKET` (confirmar con `query_database`).

## 2. Emisor: `abm/detalleTicketInterno`

- [ ] 2.1 Agregar en `eventos/170421176-FORM_SCRIPTS.js` la misma función de emisión que 1.1 (mismo
  evento fijo, mismo payload).
- [ ] 2.2 Localizar el/los handler(es) de cambio de estado y de agenda del ticket en este formulario
  e invocar ahí la función de 2.1, sin disparar nada ante un mensaje/comentario simple, y sin
  importar si el usuario que modifica es o no el asignado.
- [ ] 2.3 Verificar manualmente: un usuario interno no asignado cambia estado/agenda de un ticket y
  el broadcast se emite igual.

## 3. Emisor: `abm/emisionreclamo`

- [ ] 3.1 Localizar el handler que crea una tarea (asignación) asociada a un ticket en
  `eventos/170421171-FORM_SCRIPTS.js` (o el evento de control correspondiente).
- [ ] 3.2 Agregar ahí la misma función de emisión (mismo evento fijo, mismo payload con
  `codReclamo`/`codCliente` del ticket), sin importar si el usuario es o no el asignado.
- [ ] 3.3 Verificar manualmente: crear una tarea asociada a un ticket dispara el broadcast.

## 4. Receptor: `abm/misTicketsInterno`

- [ ] 4.1 Agregar en `eventos/170421179-FORM_ONLOAD.js` un `ControlesChat.ReSend` sobre
  `onGrillaTicketsRecargar` que invoque `cargarConteoBandejas()` (y `cargarConteoMisPendientes()`
  cuando `solapaActiva === 'mias'`) y `cargarTickets(filtrosActivos)` -- mismo patrón ya usado en
  `170421179-FORM_SCRIPTS.js:300-301`/`355-356` -- sin resetear `filtrosActivos` ni ningún campo de
  búsqueda.
- [ ] 4.2 Verificar manualmente con dos sesiones (una en `misTicketsInterno` con un filtro y un
  número de ticket cargados en la búsqueda, otra disparando un cambio desde `detalleTicketInterno`):
  la grilla y las stat cards se recargan solas, manteniendo el filtro y la búsqueda.

## 5. Receptor: `abm/misTickets`

- [ ] 5.1 Agregar en `eventos/170421172-FORM_ONLOAD.js` un `ControlesChat.ReSend` sobre
  `onGrillaTicketsRecargar` que compare `payload.codCliente` contra `_usuario.COD_CLIENTE` y, solo si
  coinciden, invoque `cargarTickets()`.
- [ ] 5.2 Verificar manualmente con dos clientes distintos: el cliente dueño del ticket modificado ve
  su grilla recargarse sola; un cliente distinto, con `misTickets` abierto al mismo tiempo, no ve
  ningún cambio.

## 6. Compilación

- [ ] 6.1 Correr `compilar_y_previsualizar` sobre cada uno de los 5 formularios tocados
  (`detalleTicket`, `detalleTicketInterno`, `emisionreclamo`, `misTicketsInterno`, `misTickets`) y
  confirmar `exitoso: true` en cada uno -- aunque sea solo edición de `.js` de eventos ya existentes
  (regla del repo: editar un evento ya existente igual requiere compilar).

## 7. Testing automatizado (Playwright)

- [ ] 7.1 Actualizar/crear `playwright/specs/misTicketsInterno.spec.js`: caso que, tras simular (o
  disparar vía UI en una segunda pestaña/contexto) un cambio de estado en un ticket desde
  `detalleTicketInterno`, verifica que la grilla de `misTicketsInterno` se recarga sin F5 y conserva
  un filtro ya aplicado.
- [ ] 7.2 Actualizar/crear `playwright/specs/misTickets.spec.js`: caso que verifica que la grilla de
  `misTickets` se recarga solo cuando el ticket modificado pertenece al cliente logueado, y no se
  recarga cuando pertenece a otro cliente.
