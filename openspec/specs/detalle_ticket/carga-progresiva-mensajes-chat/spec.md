# detalle_ticket / carga-progresiva-mensajes-chat Specification

## Purpose

Define la carga progresiva (lazy loading) del chat de `abm/detalleTicket` para que tickets con
muchos mensajes/adjuntos no rendericen todo de una sola vez, replicando el patrón de paginación de
render ya usado en el tablero Kanban de `abm/misTareas`.

## Requirements

### Requirement: Render inicial limitado a un lote de mensajes
Al recibir la respuesta de `PROC_GET_HITOS_TICKET_PORTAL` en `recargarMensajes()`,
`#contenedor-mensajes` SHALL renderizar inicialmente solo el último lote de mensajes (los más
recientes, mismo criterio de "más nuevo al final" que usa hoy el chat), en vez de iterar y agregar
al DOM la totalidad de `resultados` recibidos en una sola pasada.

#### Scenario: Ticket con más mensajes que el tamaño de lote
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve más filas que el tamaño de lote configurado
- **THEN** `#contenedor-mensajes` solo muestra inicialmente el lote más reciente, con el scroll
  posicionado al final (comportamiento actual sin cambios)

### Requirement: Carga de lotes anteriores al scrollear hacia arriba
Al llegar al tope superior de `#contenedor-mensajes` (mediante un `IntersectionObserver` sobre un
elemento centinela, mismo mecanismo que `obtenerObserverColumna`/`renderizarLotePendiente` de
`abm/misTareas`), SHALL agregarse el siguiente lote de mensajes anteriores ya presentes en el array
de resultados recibido (sin volver a invocar `PROC_GET_HITOS_TICKET_PORTAL`), preservando la
posición de scroll del usuario.

#### Scenario: Usuario scrollea hasta el tope del chat
- **WHEN** el usuario scrollea `#contenedor-mensajes` hasta el elemento centinela superior y quedan
  mensajes anteriores sin renderizar
- **THEN** se agrega el siguiente lote de mensajes anteriores al principio del contenedor, sin
  disparar una nueva llamada a `PROC_GET_HITOS_TICKET_PORTAL` y sin mover la posición de scroll
  respecto de los mensajes ya visibles

#### Scenario: No quedan más mensajes anteriores para cargar
- **WHEN** el usuario scrollea hasta el tope y ya se renderizaron todos los mensajes recibidos
- **THEN** no se muestra el indicador de carga y no se agrega ningún mensaje adicional
