## Context

Ver `proposal.md` - Why. `ControlesChat` ya es el mecanismo estándar de notificación dirigida por
SignalR en este repo (`ControlesChat.Send(destino, payload)` para emitir,
`ControlesChat.ReSend(canal, callback)` para escuchar), y `170421180-pruebaAdjuntos` ya tiene
implementado un chat en vivo completo sobre el mismo mecanismo (`chatPruebaIniciarSignalR()`), que
sirve de referencia directa para `detalleTicket`/`detalleTicketInterno`. La campana
(`Portal de Tickets/plantilla.js`) también usa `ControlesChat.ReSend` para actualizar su badge, pero
el síntoma reportado (no se actualiza en una pestaña distinta de la que generó el cambio) sugiere que
la conexión SignalR subyacente no queda abierta/confiable en todas las pestañas de una misma sesión -
mismo problema raíz potencial en los tres puntos (campana, listado de `pruebaAdjuntos?testNotificacion=1`,
y el chat en vivo nuevo de `detalleTicket`/`detalleTicketInterno`).

## Goals / Non-Goals

**Goals:**
- Silenciar el aviso falso de "No existe destinatario de SignalR" en ambos formularios.
- Reusar el patrón ya validado de `pruebaAdjuntos` para dar chat en vivo (mensajes, adjuntos, info,
  agenda, indicador de escribiendo) a `detalleTicket`/`detalleTicketInterno`.
- Encontrar y corregir la causa raíz de por qué la conexión SignalR de la campana/listado no es
  confiable fuera de la pestaña que originó el cambio.

**Non-Goals:**
- No se rediseña el mecanismo de notificación dirigida (`PROC_INS_NOTIF_MSJ_TICKET`,
  `PROC_GET_CANT_NOTIF_MSJ_TICKET`, naming de canales) - eso ya quedó resuelto en
  `ba-reactivar-notificaciones-portal-tickets`.
- No se migra `pruebaAdjuntos` del prototipo `CHAT_PRUEBA` a `ControlesChat` real, ni se cambia su
  comportamiento salvo el fix puntual de conexión si la causa raíz resulta compartida.

## Decisions

- **Reusar `ControlesChat.ReSend` + filtro de eco por origen**, igual que `chatPruebaIniciarSignalR()`
  en `pruebaAdjuntos` (filtro `desde === codUsuarioActual`/`desde === codClienteTicket` según el
  formulario), en vez de introducir un mecanismo de polling o un nuevo canal. Alternativa descartada:
  polling periódico del estado del ticket - se descarta porque ya existe infraestructura SignalR
  funcionando y agregar polling duplicaría carga sin necesidad.
- **Un único listener por formulario que dispara todas las recargas necesarias** (`recargarMensajes()`,
  `recargarInfoTicket()`, `recargarPresupuesto()`, `actualizarContadorAdjuntos()`,
  `recargarInformacionAgenda()`), en vez de un canal separado por tipo de dato. Más simple y
  suficiente: el volumen de eventos es bajo (un mensaje humano por vez) y las funciones de recarga ya
  son idempotentes y baratas.
- **Indicador de "escribiendo" con el mismo throttle (~600ms) y mecanismo que `pruebaAdjuntos`**: se
  reusa tal cual en vez de inventar un nuevo esquema, para mantener comportamiento consistente entre
  los tres formularios de chat.
- **Diagnóstico de la campana antes de tocar su código**: no se asume de entrada que el fix es "igual
  que en pruebaAdjuntos" - primero hay que confirmar con los logs/consola de SignalR si la conexión
  se cae, no se abre, o se abre pero el canal de esa pestaña no quedó suscripto. Alternativa
  descartada: aplicar un fix genérico (reconectar siempre al volver el foco a la pestaña) sin
  diagnóstico, porque podría enmascarar un bug distinto (p.ej. un único canal global compartido entre
  pestañas en vez de uno por conexión).

## Risks / Trade-offs

- [Silenciar el error de "No existe destinatario" podría ocultar un futuro fallo real de SignalR no
  relacionado con la conexión del destinatario] → acotar el silencio estrictamente al caso de
  destinatario no conectado (no a cualquier excepción de `ControlesChat.Send`), verificando el
  mensaje/código de error antes de descartarlo.
- [El filtro de eco por `codUsuarioActual`/`codClienteTicket` puede fallar si dos sesiones del mismo
  usuario están abiertas en pestañas distintas - un mensaje propio desde otra pestaña se ignoraría
  como "eco" cuando en realidad otra pestaña sí necesita refrescarse] → validar explícitamente este
  caso en pruebas manuales (dos pestañas del mismo usuario) antes de dar por cerrado el fix de
  multi-pestaña.
- [La causa raíz del problema de la campana podría no ser aplicable 1:1 a `detalleTicket`/
  `detalleTicketInterno` si la plantilla y los formularios manejan la conexión SignalR de forma
  distinta] → tratar el diagnóstico de la campana como una tarea separada de verificación, no asumir
  que el fix de uno resuelve el otro sin confirmarlo.

## Migration Plan

Cambios de JS de eventos ya existentes - no hay migración de datos. Después de cada tanda de cambios
estructurales (si los hay, p.ej. un control nuevo para el indicador de "escribiendo") correr
`compilar_y_previsualizar` y validar manualmente en los tres formularios antes de dar la tarea por
terminada. Sin rollback especial más allá de revertir el JS editado si algo regresiona.
