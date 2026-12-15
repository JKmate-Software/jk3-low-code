**Tarea JKmate:** #6964 -- Eliminar badge-fecha-chat y mostrar anio en fecha inline del hito (detalleTicket/Interno)

## Why

El badge flotante `#badge-fecha-chat` (agregado en el change archivado
`2026-11-24-ba-anio-badge-fecha-chat`) que aparece al hacer scroll sobre el chat para indicar el
año de los mensajes fuera de pantalla generó confusión: el usuario pide un enfoque más directo,
mostrando el año junto a la hora que ya se ve en cada hito del chat, sin un elemento flotante
aparte.

## What Changes

- Se elimina el control `#badge-fecha-chat` y toda la lógica que lo actualizaba
  (`actualizarBadgeFechaSegunScroll()`, `formatearFechaBadge(fechaRaw)`) en `abm/detalleTicket` y
  `abm/detalleTicketInterno`. **BREAKING** (deja de existir el badge flotante que se agregó en el
  change anterior).
- La fecha inline que ya se muestra en cada hito del chat (ej. "18 nov 11:34") pasa a incluir el
  año antes de la hora cuando el hito pertenece a un año distinto al actual (ej.
  "18 nov 2020 11:34"), reusando `formatearFechaConAnioSiCorresponde(fecha)`.

## Capabilities

### New Capabilities
- `detalle_ticket/anio-fecha-inline-hito-chat`: la fecha inline de cada hito del chat de
  `abm/detalleTicket` incluye el año cuando el hito es de un año distinto al actual.
- `detalle_ticket_interno/anio-fecha-inline-hito-chat`: la fecha inline de cada hito del chat de
  `abm/detalleTicketInterno` incluye el año cuando el hito es de un año distinto al actual.

### Modified Capabilities
- `detalle_ticket/anio-badge-fecha-chat`: se elimina el requirement (el badge flotante deja de
  existir); el comportamiento de mostrar el año se migra a la nueva capability
  `anio-fecha-inline-hito-chat`.
- `detalle_ticket_interno/anio-badge-fecha-chat`: ídem, para `abm/detalleTicketInterno`.

## Impact

- Código/formulario afectado:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`: eliminar
    `actualizarBadgeFechaSegunScroll()`, `formatearFechaBadge(fechaRaw)` y el listener de scroll
    `scroll.badgeFecha`; modificar la función que arma el hito del chat (usa
    `const fecha = formatearFecha(hito.FECHA_HORA);` y pinta `data-fecha-hito="${hito.FECHA_HORA}"`)
    para aplicar `formatearFechaConAnioSiCorresponde`.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`: mismos
    cambios (tres apariciones de `const fecha = formatearFecha(hito.FECHA_HORA);` en ese archivo).
- Tools MCP para el cambio estructural: `eliminar_control` (para `#badge-fecha-chat` en ambos
  formularios) + `compilar_y_previsualizar` después de guardar los `.js` y de cualquier cambio de
  estructura, en cada formulario.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna.
- Tests E2E: actualizar `playwright/specs/detalleTicket.spec.js` y
  `playwright/specs/detalleTicketInterno.spec.js` (reemplazar el caso que verificaba el badge por
  uno que verifique la fecha inline del hito con y sin año).
