**Tarea JKmate:** #6921 -- Replicar estilos de "Adjuntar archivo" de misTareas en detalleTicket, detalleTicketInterno y emisionreclamo

## Why

El modal "Adjuntar archivo" de `abm/misTareas` fue rediseñado (modal más chico, sin botón
"Agregar", subida automática al seleccionar el archivo) pero ese mismo patrón visual/funcional
todavía no se replicó en `abm/detalleTicket`, `abm/detalleTicketInterno` ni `abm/emisionreclamo`,
que siguen con la versión vieja (modal grande, botón "Agregar" explícito). Esto genera
inconsistencia de UX entre formularios que cumplen la misma función (adjuntar un archivo a un
ticket/tarea).

## What Changes

- `abm/detalleTicket`: modal `#modal-adjuntar-archivos` pasa de `modal-lg` a `modal-md`; se
  elimina el botón "Agregar" (`#BTN_AGREGAR_AD`) y el panel que lo envuelve (`#1704293`); el input
  file (`#SUBIR_ADJUNTO`) queda suelto en el modal-body (`col-12`, clase `jkmt-dropzone-file`) y
  sube el archivo automáticamente al seleccionarlo.
- `abm/detalleTicketInterno`: mismo cambio sobre `#modal-adjuntar-archivos` (`modal-lg` →
  `modal-md`, elimina `#BTN_AGREGAR_ADJ`, input `#SUBIR_ADJUNTOS` con upload automático).
- `abm/emisionreclamo`: **BREAKING** (cambia comportamiento observable para el cliente) — se
  elimina el panel general `#1704291` que hoy agrupa input + grilla + botón; el input de adjunto
  pasa a vivir directo en el formulario (debajo de Descripción, `RESPONSIVE: col-md-4`) con upload
  automático (clase `jkmt-dropzone-file`, reemplaza el CSS manual `ADJUNTO_XU`); se elimina el
  botón "Agregar" (`#BTN_AGREGAR_AD`); la grilla de adjuntos pasa a un panel propio
  (`panel-sin-header`, `col-12`); el modal `#modal-adjunto-pendiente` (y su lógica de "adjunto
  pendiente de agregar") deja de tener sentido con upload automático y se ajusta o se retira.

## Capabilities

### New Capabilities
- `detalle_ticket/modal-adjuntar-archivo-sin-boton`: tamaño y comportamiento (sin botón, upload
  automático) del modal "Adjuntar archivo" de `detalleTicket`.
- `detalle_ticket_interno/modal-adjuntar-archivo-sin-boton`: mismo comportamiento para el modal
  "Adjuntar archivo" de `detalleTicketInterno`.

### Modified Capabilities
- `emisionreclamo/alerta-adjunto-pendiente-guardar`: la lógica actual (botón "Agregar", modal de
  adjunto pendiente al guardar, grilla compartiendo panel con el input y el botón) deja de aplicar
  tal cual — el upload pasa a ser automático al seleccionar el archivo, ya no existe un estado de
  "adjunto seleccionado pero no agregado", y la grilla se muestra en un panel propio en vez de
  compartir panel con el input.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/` — modal `#modal-adjuntar-archivos`
    (`COD_PROCESO_SISTEMA_CONTROL 1704287`), input `#SUBIR_ADJUNTO` (`1704288`), botón
    `#BTN_AGREGAR_AD` (`1704289`), panel `#1704293`.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` — modal `#modal-adjuntar-archivos`
    (`17042284`), input `#SUBIR_ADJUNTOS` (`17042287`), botón `#BTN_AGREGAR_ADJ` (`17042288`).
  - `JK3-ADA/Forms/170421171-emisionreclamo/` — panel `#1704291`, input `#CONTROL_FORM_1704259`,
    grilla `#CONTROL_FORM_1704263`, botón `#BTN_AGREGAR_AD` (`1704267`), campo Descripción
    `#MENSAJE` (`1704258`), modal `#modal-adjunto-pendiente` (`170772643`).
  - Referencia (sin tocar): `JK3-ADA/Forms/170421183-misTareas/`, modal
    `#modal-adjuntar-archivos-tarea` (`170772629`), input `#INPUT_ADJ` (`17042423`).
- **Tools MCP**: `modificar_control` (cambiar tamaño de modal, clases, `RESPONSIVE`),
  `eliminar_control` (botones "Agregar" y paneles que quedan vacíos), `mover_control`
  (reubicar input/grilla a su panel final). Eventos JS existentes (`onClick` del botón "Agregar",
  `onChange`/equivalente del input) se migran editando directamente el `.js` en `eventos/` de cada
  formulario, o con `crear_evento_control` si el disparador cambia de control.
- **Cambios de BD**: sin cambios de esquema (no hay DDL ni INSERT involucrados; es un cambio
  puramente de UI/JS de eventos).
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
