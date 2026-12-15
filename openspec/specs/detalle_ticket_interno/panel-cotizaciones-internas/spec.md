# panel-cotizaciones-internas Specification

## Purpose

Agrupa en un único lugar, debajo de "Presupuesto asociado", el botón para pedir una cotización
interna y el historial de las cotizaciones internas ya pedidas en ese ticket, sin depender de
desplazarse por el chat general de hitos para encontrarlas.

## Requirements

### Requirement: Panel "Cotizaciones internas"
`abm/detalleTicketInterno` SHALL mostrar un panel "Cotizaciones internas" ubicado debajo del panel
"Presupuesto asociado". Este panel contiene el botón "Enviar Cotización Interna" (ver
`detalle_ticket_interno/envio-cotizacion-interna`) y, debajo, el listado de los hitos de cotización
interna de ese ticket.

#### Scenario: Panel visible debajo de Presupuesto asociado
- **WHEN** un usuario interno abre `abm/detalleTicketInterno`
- **THEN** ve el panel "Cotizaciones internas" inmediatamente debajo del panel "Presupuesto
  asociado"

### Requirement: Listado de hitos de cotización interna en el panel
El panel "Cotizaciones internas" SHALL listar cada hito que `PROC_GET_HITOS_TICKET_PORTAL` marque
como cotización interna, con el mismo texto Markdown renderizado y la misma paleta de colores
(`detalle_ticket_interno/color-hito-cotizacion-interna`) que se usa en el chat general.

#### Scenario: Ticket con cotizaciones internas enviadas
- **WHEN** el ticket tiene uno o más hitos marcados como cotización interna
- **THEN** el panel "Cotizaciones internas" los lista, cada uno con su texto Markdown renderizado y
  el color correspondiente a si el emisor es el usuario logueado o el usuario destino

#### Scenario: Ticket sin cotizaciones internas
- **WHEN** el ticket no tiene ningún hito marcado como cotización interna
- **THEN** el panel "Cotizaciones internas" muestra el botón "Enviar Cotización Interna" sin ningún
  hito listado debajo

### Requirement: Los hitos de cotización interna también se muestran en el chat general
Un hito marcado como cotización interna SHALL seguir mostrándose también en el chat general de
hitos del ticket (con su color morado correspondiente), sin que su presencia en el panel
"Cotizaciones internas" lo excluya de ahí. El botón "Enviar Cotización Interna" NO se duplica en el
chat general.

#### Scenario: Mismo hito visible en ambos lugares
- **WHEN** se envía una cotización interna
- **THEN** el hito resultante aparece tanto en el panel "Cotizaciones internas" como en el chat
  general de hitos del ticket, sin duplicar el dato en la base (una sola fila de hito)
