# color-hito-cotizacion-interna Specification

## Purpose

Distingue visualmente, con una paleta morada propia, los hitos de cotización interna del resto de
los mensajes del chat de un ticket, para que un usuario interno los identifique de un vistazo sin
tener que leer el contenido.

## Requirements

### Requirement: Campo distintivo de cotización interna en PROC_GET_HITOS_TICKET_PORTAL
`PROC_GET_HITOS_TICKET_PORTAL` SHALL devolver, para cada hito, un campo que indique si ese hito
corresponde a una cotización interna (ver `detalle_ticket_interno/envio-cotizacion-interna`). Para
cualquier hito que no sea una cotización interna, ese campo SHALL indicar que no lo es, preservando
el comportamiento actual de todos los campos existentes del procedure.

#### Scenario: Hito de cotización interna
- **WHEN** se consulta `PROC_GET_HITOS_TICKET_PORTAL` para un ticket que tiene un hito generado por
  el envío de una cotización interna
- **THEN** la fila de ese hito indica que corresponde a una cotización interna

#### Scenario: Hito que no es cotización interna
- **WHEN** se consulta `PROC_GET_HITOS_TICKET_PORTAL` para un hito de tipo `MENSAJE` común o
  `CAMBIO_ESTADO`
- **THEN** la fila de ese hito indica que no corresponde a una cotización interna, y el resto de
  los campos devueltos no cambia respecto del comportamiento anterior

### Requirement: Paleta morada con tono por emisor/receptor
El evento `FORM_SCRIPTS` que renderiza el chat de hitos de `abm/detalleTicketInterno` SHALL pintar
todo hito marcado como cotización interna con una paleta morada, usando un tono cuando el emisor del
hito es el usuario logueado y otro tono distinto cuando el emisor es el usuario destino -- con el
mismo criterio de "tono propio vs tono ajeno" que ya aplica hoy a los mensajes comunes (función
`construirMensaje`), pero reemplazando esa paleta por la morada. Esto aplica tanto en el chat
general como en el panel `detalle_ticket_interno/panel-cotizaciones-internas`.

#### Scenario: Cotización interna enviada por el usuario logueado
- **WHEN** se renderiza un hito de cotización interna cuyo emisor es el usuario actualmente logueado
- **THEN** el globo se pinta con el tono morado correspondiente a "mensaje propio"

#### Scenario: Cotización interna enviada por otro usuario
- **WHEN** se renderiza un hito de cotización interna cuyo emisor no es el usuario actualmente
  logueado
- **THEN** el globo se pinta con el tono morado correspondiente a "mensaje ajeno"

#### Scenario: Mensaje común no usa la paleta morada
- **WHEN** se renderiza un hito que no está marcado como cotización interna
- **THEN** el globo conserva la paleta de colores existente antes de este cambio (sin aplicar
  ningún tono morado)
