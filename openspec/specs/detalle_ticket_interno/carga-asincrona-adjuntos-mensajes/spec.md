# detalle_ticket_interno / carga-asincrona-adjuntos-mensajes Specification

## Purpose

Define cómo el chat de `abm/detalleTicketInterno` debe mostrar los mensajes y sus adjuntos sin que
la carga de uno bloquee ni corra en una condición de carrera impredecible respecto de la del otro.

## Requirements

### Requirement: Los mensajes se muestran de forma consistente frente a la carga de adjuntos
Al invocar `recargarMensajes()` en `abm/detalleTicketInterno`, el resultado visible en
`#contenedor-mensajes` SHALL ser independiente de cuál de las dos llamadas —
`PROC_GET_HITOS_TICKET_PORTAL` o `PROC_GET_ADJUNTOS_TICKET_PORTAL` — resuelve primero: los mensajes
se muestran apenas responde `PROC_GET_HITOS_TICKET_PORTAL`, sin depender de que
`window.adjuntosPorMensaje` ya esté poblado en ese momento (hoy ambas llamadas corren en paralelo
sin coordinación, lo que puede dejar un adjunto sin mostrarse hasta recargar la página).

#### Scenario: PROC_GET_ADJUNTOS_TICKET_PORTAL responde después que PROC_GET_HITOS_TICKET_PORTAL
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` resuelve y puebla `#contenedor-mensajes` antes de que
  `PROC_GET_ADJUNTOS_TICKET_PORTAL` haya resuelto
- **THEN** los mensajes con adjunto muestran el estado de carga en vez de quedar sin su bloque de
  adjunto hasta un refresh manual (F5)

### Requirement: Estado de carga por mensaje mientras su adjunto no llegó
Mientras `window.adjuntosPorMensaje` todavía no contiene entrada para un `hito.COD_MENSAJE_CLIENTE`
con `hito.ADJUNTOS > 0`, `construirMensaje(hito)` SHALL renderizar en el lugar del bloque de
adjunto (`bloqueAdjunto`) el componente de "dots" de carga ya existente en la plantilla.

#### Scenario: Mensaje con adjunto todavía no cargado
- **WHEN** `construirMensaje` procesa un `hito` con `ADJUNTOS > 0` y
  `window.adjuntosPorMensaje[String(hito.COD_MENSAJE_CLIENTE)]` todavía no existe
- **THEN** la burbuja de ese mensaje muestra el componente de dots de carga en el lugar del adjunto

### Requirement: El adjunto reemplaza el estado de carga sin re-render completo
Cuando `PROC_GET_ADJUNTOS_TICKET_PORTAL` resuelve y popula `window.adjuntosPorMensaje` para un
`COD_MENSAJE_CLIENTE` cuyo mensaje ya está renderizado con el estado de carga, el bloque de adjunto
de ese mensaje puntual SHALL actualizarse con el adjunto real, sin reconstruir ni volver a pintar el
resto de `#contenedor-mensajes`.

#### Scenario: Adjunto llega después de que el mensaje ya se mostró con dots de carga
- **WHEN** `PROC_GET_ADJUNTOS_TICKET_PORTAL` resuelve con el adjunto de un mensaje que ya está
  visible mostrando dots de carga
- **THEN** ese mensaje puntual actualiza su bloque de adjunto al contenido real sin que el usuario
  necesite refrescar la página (F5) ni se pierda la posición de scroll del chat
