# detalle_ticket / carga-asincrona-adjuntos-mensajes Specification

## Purpose

Define cómo el chat de `abm/detalleTicket` debe mostrar los mensajes y sus adjuntos sin que la
carga de uno bloquee ni corra en una condición de carrera impredecible respecto de la del otro.

## Requirements

### Requirement: Los mensajes se muestran sin esperar a los adjuntos
Al invocar `recargarMensajes()` en `abm/detalleTicket`, la llamada a `PROC_GET_HITOS_TICKET_PORTAL`
SHALL dispararse sin esperar a que resuelva la llamada a `PROC_GET_ADJUNTOS_TICKET_PORTAL`, de modo
que `#contenedor-mensajes` se puebla con los mensajes apenas responde `PROC_GET_HITOS_TICKET_PORTAL`,
sin importar cuál de las dos llamadas termina primero.

#### Scenario: PROC_GET_HITOS_TICKET_PORTAL responde antes que PROC_GET_ADJUNTOS_TICKET_PORTAL
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` resuelve antes que `PROC_GET_ADJUNTOS_TICKET_PORTAL` al
  entrar a `abm/detalleTicket`
- **THEN** `#contenedor-mensajes` muestra los mensajes de inmediato, sin esperar la respuesta de
  `PROC_GET_ADJUNTOS_TICKET_PORTAL`

### Requirement: Estado de carga por mensaje mientras su adjunto no llegó
Mientras `window.adjuntosPorMensaje` todavía no contiene entrada para un `hito.COD_MENSAJE_CLIENTE`
con `hito.ADJUNTOS > 0`, `construirMensaje(hito)` SHALL renderizar en el lugar del bloque de
adjunto (`bloqueAdjunto`) el componente de "dots" de carga ya existente en la plantilla, en vez de
omitir el bloque o mostrar un adjunto vacío/roto.

#### Scenario: Mensaje con adjunto todavía no cargado
- **WHEN** `construirMensaje` procesa un `hito` con `ADJUNTOS > 0` y
  `window.adjuntosPorMensaje[String(hito.COD_MENSAJE_CLIENTE)]` todavía no existe
- **THEN** la burbuja de ese mensaje muestra el componente de dots de carga en el lugar del adjunto

### Requirement: El adjunto reemplaza el estado de carga sin re-render completo
Cuando `PROC_GET_ADJUNTOS_TICKET_PORTAL` resuelve y popula `window.adjuntosPorMensaje` para un
`COD_MENSAJE_CLIENTE` cuyo mensaje ya está renderizado con el estado de carga, el bloque de
adjunto de ese mensaje puntual (`#mensaje-<COD_MENSAJE_CLIENTE> .bloqueAdjunto`, o selector
equivalente) SHALL actualizarse con el adjunto real, sin reconstruir ni volver a pintar el resto de
`#contenedor-mensajes`.

#### Scenario: Adjunto llega después de que el mensaje ya se mostró con dots de carga
- **WHEN** `PROC_GET_ADJUNTOS_TICKET_PORTAL` resuelve con el adjunto de un mensaje que ya está
  visible en `#contenedor-mensajes` mostrando dots de carga
- **THEN** ese mensaje puntual actualiza su bloque de adjunto al contenido real (imagen, PDF o
  DOC/DOCX según corresponda) sin que el usuario necesite refrescar la página (F5) ni se pierda la
  posición de scroll del chat
