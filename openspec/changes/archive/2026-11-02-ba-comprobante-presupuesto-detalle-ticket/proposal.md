**Tarea JKmate:** #6563 -- Detalle de comprobante ausente en detalleTicket y texto de confirmacion incorrecto en presupuesto ya resuelto

## Why

En `abm/detalleTicket` la tarjeta de presupuesto no muestra número de comprobante ni importe, aunque
el webservice ya los devuelve. En `abm/detalleTicketInterno` el texto "Por favor revisa y confirma
para continuar." se muestra siempre junto al comprobante, incluso cuando el presupuesto ya fue
Aprobado o Rechazado, lo cual confunde al usuario interno.

## What Changes

- En `abm/detalleTicket`: `cargarPresupuesto()` agrega número de comprobante e importe a la tarjeta
  de presupuesto, para todo estado (Pendiente, Aprobado o Rechazado).
- En `abm/detalleTicketInterno`: `cargarPresupuesto()` separa el texto "Por favor revisa y confirma
  para continuar." del bloque de comprobante + importe, y lo condiciona a
  `ESTADO_PRESUPUESTO === "Pendiente de aprobacion"` (mismo criterio que ya usa `abm/detalleTicket`
  para su propio texto "revise y confirme para continuar").
- Sin cambios de comportamiento en el texto de confirmación de `abm/detalleTicket`, que ya está
  correctamente condicionado.

## Capabilities

### New Capabilities
- `detalle_ticket/comprobante-importe-presupuesto`: la tarjeta de presupuesto en `abm/detalleTicket`
  muestra número de comprobante e importe, para cualquier estado del presupuesto.
- `detalle_ticket_interno/texto-confirmacion-presupuesto-pendiente`: el texto "revisa y confirma
  para continuar" en `abm/detalleTicketInterno` solo se muestra cuando el presupuesto está Pendiente
  de aprobación.

### Modified Capabilities
(ninguna -- el comportamiento existente de descarga de comprobante y de aprobar/rechazar no cambia)

## Impact

- Código/formulario afectado:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` -- función
    `cargarPresupuesto()` (línea ~127-178).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` -- función
    `cargarPresupuesto()` (línea ~428-481).
- Tools MCP para el cambio estructural: ninguna -- es edición directa de JS de un evento ya existente
  (`crear_evento_control`/similares no aplica), igual se requiere `compilar_y_previsualizar` después
  de editar cada `.js`.
- Cambios de BD: sin cambios de esquema. `PROC_GET_PRES_TICKET_PORTAL` ya expone `NRO_COMPROBANTE` e
  `IMPORTE` en ambos formularios, sin modificar.
- Dependencias nuevas: ninguna.
