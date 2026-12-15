**Tarea JKmate:** #6923 -- Mostrar anio en badge de fecha del chat cuando difiere del anio actual

## Why

En `abm/detalleTicketInterno` y `abm/detalleTicket`, el badge `#badge-fecha-chat` muestra la fecha
del chat en formato "18 de noviembre" sin importar el año, lo que genera ambigüedad al ver un chat
de un año anterior: no queda claro si la fecha corresponde al año en curso o no.

## What Changes

- El badge `#badge-fecha-chat` de `abm/detalleTicketInterno` y `abm/detalleTicket` incluye el año
  al final del texto ("18 de noviembre 2025") cuando la fecha representada pertenece a un año
  distinto al actual.
- Cuando la fecha pertenece al año en curso, el badge mantiene el formato actual sin año ("18 de
  noviembre").

## Capabilities

### New Capabilities
- `detalle_ticket_interno/anio-badge-fecha-chat`: año visible en `#badge-fecha-chat` cuando la
  fecha del chat es de un año distinto al actual, en `abm/detalleTicketInterno`.
- `detalle_ticket/anio-badge-fecha-chat`: año visible en `#badge-fecha-chat` cuando la fecha del
  chat es de un año distinto al actual, en `abm/detalleTicket`.

### Modified Capabilities
(ninguna)

## Impact

- Código/formulario afectado: `abm/detalleTicketInterno` y `abm/detalleTicket`, elemento
  `#badge-fecha-chat` (lógica de formateo de fecha del chat, en el/los evento(s) JS que pintan
  ese badge en cada formulario).
- Tools MCP: no se prevén cambios estructurales de control (el badge ya existe); la
  implementación es ajuste de lógica dentro de un evento ya existente -- se edita el `.js`
  directamente (ver `AGENTS.md` de cada formulario para ubicar el evento puntual).
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas: ninguna.
