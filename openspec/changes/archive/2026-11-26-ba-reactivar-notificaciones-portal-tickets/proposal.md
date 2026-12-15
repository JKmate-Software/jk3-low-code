**Tarea JKmate:** #6961 -- Reactivar notificaciones en detalleTicket, detalleTicketInterno, pruebaAdjuntos y en la plantilla Portal de tickets

## Why

El mecanismo de notificaciones 1 a 1 de mensaje nuevo en tickets (ticket #6502, change
`ba-notificaciones-mensaje-ticket`) ya fue implementado y validado, pero quedó deshabilitado
temporalmente (código comentado a pedido del desarrollador) en los tres formularios y en la
plantilla. Se pide reactivarlo tal cual funcionaba, generalizando la campana de notificaciones de la
plantilla a todos los usuarios en vez de dejarla acotada al usuario de prueba `COD_USUARIO=34`.

## What Changes

- Descomentar el código de notificación dirigida ya existente en `abm/detalleTicket`
  (`notificarMensajeNuevoAUsuario` + su disparo tras `enviarMensaje()`).
- Descomentar el código de notificación dirigida ya existente en `abm/detalleTicketInterno`
  (`notificarMensajeNuevoACliente`, `notificarMensajeNuevoAUsuario` + sus disparos tras
  `enviarMensaje()`).
- Descomentar la vista de notificaciones reales ya existente en `abm/pruebaAdjuntos`
  (activada por `?testNotificacion`) -- en este formulario el código ya está activo, no hay nada
  comentado pendiente (ver Impact).
- Descomentar y **generalizar** la campana de notificaciones de la plantilla "Portal de Tickets":
  `esUsuarioCampanaNotificaciones()` queda visible para cualquier usuario (ya no condicionada a
  `COD_USUARIO=34`), junto con el HTML (`plantilla.html`) y CSS (`plantilla.css`) correspondientes.
  **BREAKING** respecto del comportamiento documentado hasta ahora: la campana deja de estar acotada
  al usuario de prueba.

## Capabilities

### New Capabilities
(ninguna -- se reactiva funcionalidad ya documentada)

### Modified Capabilities
- `portal_de_tickets/campana-notificaciones`: la visibilidad de la campana deja de estar acotada a
  `COD_USUARIO=34` y pasa a mostrarse para cualquier usuario logueado; el conteo y los canales de
  socket dejan de ser fijos (`...U34`) y pasan a depender del usuario/cliente de la sesión actual.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`: descomentar
    `estadoActual.codUsuarioAsignado` (línea ~30) y el bloque de las dos funciones de notificación
    (línea ~828 en adelante) + su llamada en `enviarMensaje()` (línea ~817).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`: descomentar
    `estadoActual.codClienteTicket` (línea ~128) y el bloque de las tres funciones de notificación
    (línea ~1177 en adelante) + sus dos llamadas en `enviarMensaje()` (líneas ~1165-1166).
  - `JK3-ADA/Forms/170421180-pruebaAdjuntos/`: sin cambios -- la vista `?testNotificacion` ya está
    activa en este formulario (`FORM_onLoad.js`), nada queda comentado ahí.
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: descomentar el bloque de las 4 funciones +
    el `$(document).ready` (línea ~166 en adelante), quitando además la restricción
    `COD_USUARIO=34` (el código comentado ya trae `esUsuarioCampanaNotificaciones()` devolviendo
    `true` sin condición, así que alcanza con descomentar tal cual).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html`: descomentar el bloque del ícono de campana
    (línea ~113-120).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`: verificar que las reglas de
    `#campana-notificaciones` sigan vigentes (hoy aparecen sin comentar en `plantilla.css:2332`, no
    requieren cambio).
- **Tools MCP para el cambio estructural**: ninguna -- es edición directa de `.js`/`.html`/`.css` ya
  existentes (eventos ya creados, sin cambios de control/estructura). Protocolo de compilación igual
  aplica: `compilar_y_previsualizar` tras la tanda de cambios.
- **Cambios de BD**: sin cambios de esquema -- la tabla y los stored procedures de notificaciones
  (`PROC_INS_NOTIF_MSJ_TICKET`, `PROC_GET_CANT_NOTIF_MSJ_TICKET`, `PROC_LIST_NOTIF_MSJ_TICKET`,
  `PROC_MARCAR_VISTA_NOTIF_TICKET`, `PROC_MARCAR_TODAS_NOTIF_TICKET`) ya existen y ya están
  linkeados en los `dependencias.json` de los tres formularios y de la plantilla.
- **Dependencias nuevas a declarar**: ninguna -- todos los webservices involucrados ya figuran en
  `dependencias/dependencias.json` de `170421168-detalleTicket`, `170421176-detalleTicketInterno` y
  `170421180-pruebaAdjuntos`.
