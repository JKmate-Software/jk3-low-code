**Tarea JKmate:** #6404 -- Click en nro de ticket abre detalle (misTickets / misTicketsInterno)

## Why

En la grilla de tickets de `misTickets` y `misTicketsInterno`, el número de ticket (columna
`COD_RECLAMO`) se muestra como texto sin ningún handler de click, mientras que el botón de
acciones de la misma fila sí abre el detalle. Esto genera una interacción inconsistente: el
usuario espera poder clickear el número del ticket (patrón habitual de grillas con IDs) y hoy no
pasa nada.

## What Changes

- En `misTickets`, al clickear el número de ticket (`#T-xxxx`) en la grilla se abre el mismo
  detalle que abre hoy el botón de acciones (`/abm/detalleTicket?nroTicket=...`).
- En `misTicketsInterno`, al clickear el número de ticket en la grilla se abre el mismo detalle
  interno que abre hoy el botón de acciones (`/abm/detalleTicketInterno?nroTicket=...`).
- En ambos formularios, click del medio sobre el número de ticket abre el detalle en una nueva
  pestaña, igual que ya ocurre hoy sobre el botón de acciones.
- El número de ticket se muestra con cursor tipo puntero para indicar que es interactivo.
- No hay cambios de alcance en el botón de acciones existente ni en el resto de columnas de la
  grilla.

## Capabilities

### New Capabilities
- `misTickets/click-numero-ticket-abre-detalle`: click (normal y del medio) sobre el número de
  ticket de la grilla de misTickets abre el detalle del ticket.
- `misTicketsInterno/click-numero-ticket-abre-detalle-interno`: click (normal y del medio) sobre
  el número de ticket de la grilla de misTicketsInterno abre el detalle interno del ticket.

### Modified Capabilities

(ninguna -- no hay requisitos existentes de otra capability que cambien)

## Impact

- Código/formulario afectado:
  - `JK3-ADA/Forms/170421172-misTickets/eventos/170421172-FORM_SCRIPTS.js` -- función
    `cargarTickets()`, donde se arma `el.COD_RECLAMO` (hoy un `<span>` de estilo, sin handler).
  - `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` -- función
    equivalente, misma propiedad `el.COD_RECLAMO` (línea ~818).
- Tools MCP: ninguna -- es edición directa de un evento `.js` ya existente en ambos formularios
  (no requiere `crear_evento_*`), pero sí requiere correr `compilar_y_previsualizar` después del
  cambio en cada formulario (regla del repo para eventos existentes).
- Cambios de BD: sin cambios de esquema. No hay DDL ni INSERT involucrados.
- Dependencias nuevas: ninguna -- se reutilizan las funciones ya existentes `verTicket(codReclamo)`
  y `abrirTicketNuevaPestana(event, codReclamo)`, ya definidas en cada `FORM_SCRIPTS.js`. No hay
  webservice/browser/reporte nuevo que declarar en `dependencias/dependencias.json`.
