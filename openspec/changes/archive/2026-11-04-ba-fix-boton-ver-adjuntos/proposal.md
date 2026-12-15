**Tarea JKmate:** #6639 -- Boton "Ver" de adjuntos no funciona en detalleTicket, detalleTicketInterno y misTareas

## Why

En los formularios `abm/detalleTicket`, `abm/detalleTicketInterno` y `abm/misTareas`, la grilla de
adjuntos precargados (previa al guardado del ticket/tarea) muestra dos acciones por fila: "Ver" y
"Borrar". "Borrar" funciona correctamente en los tres, pero "Ver" no tiene ningún efecto al hacer
click — el usuario no puede revisar la imagen que acaba de adjuntar antes de confirmar el
ticket/tarea. Tarea JKmate #6639 (BAUTISTAR).

## What Changes

- Implementar (o corregir) el handler del botón "Ver" de la grilla de adjuntos precargados en los
  tres formularios afectados, de forma que abra la vista previa de la imagen en una ventana/pestaña
  nueva.
- El botón "Borrar" no se modifica.
- Alcance acotado a adjuntos de tipo imagen (ver `ADJUNTO_EXTENCION`); otros tipos de adjunto quedan
  fuera de esta corrección.

## Capabilities

### New Capabilities
- `detalle_ticket/boton-ver-adjunto-precargado`: el botón "Ver" de la grilla de adjuntos
  precargados de `abm/detalleTicket` abre la vista previa de la imagen en una pestaña nueva.
- `detalle_ticket_interno/boton-ver-adjunto-precargado`: idem para `abm/detalleTicketInterno`.
- `misTareas/boton-ver-adjunto-precargado`: idem para `abm/misTareas`.

### Modified Capabilities
(ninguna — no se encontró spec existente que ya documente el comportamiento de este botón en
ninguno de los tres formularios)

## Impact

- Código/formulario afectado:
  - `JK3-ADA/Forms/170421168-detalleTicket/` (eventos de la grilla de adjuntos precargados)
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` (idem)
  - `JK3-ADA/Forms/170421183-misTareas/` (idem)
- Tools MCP: si el handler del botón "Ver" ya existe como evento de columna de grilla
  (`crear_evento_columna_grilla`/edición directa del `.js` si el evento ya existe), no se requiere
  cambio estructural de `form.json`; se confirma al revisar el `AGENTS.md` de cada formulario y el
  estado actual del evento.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas en `dependencias/dependencias.json`: ninguna prevista (la apertura de la vista
  previa se resuelve armando la URL del adjunto a partir de campos ya disponibles — `ADJUNTO_RUTA`/
  `ADJUNTO_NOMBRE`/`ADJUNTO_EXTENCION` — y abriendo una ventana nueva, sin invocar un webservice
  adicional). A confirmar durante el diseño si el patrón usado en otros formularios para "Ver" un
  adjunto ya resuelve esto sin dependencias nuevas.
