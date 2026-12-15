**Tarea JKmate:** #6666 -- Alertar adjunto pendiente de agregar al guardar ticket en emisionReclamo

## Why

En `emisionReclamo`, si el usuario selecciona un archivo en el input de Adjunto pero no presiona
"Agregar" antes de "Guardar", el ticket se crea sin avisar que ese archivo nunca se subió. El
usuario queda con la falsa impresión de que el adjunto quedó cargado.

## What Changes

- Al presionar "Guardar", validar si el input file de Adjunto tiene un archivo seleccionado que
  todavía no fue agregado a la grilla de adjuntos.
- Si hay un archivo pendiente, abrir un modal (mismo formato que el modal "Finalizar ticket" de
  `mi-abm/detalleTicketInterno`: header con título, cuerpo explicando que hay un adjunto sin
  cargar y que para subirlo hay que presionar "Agregar", y abajo los botones "Cancelar"/"Guardar"
  alineados a la derecha) y frenar el guardado hasta que el usuario decida en el modal: "Cancelar"
  cierra el modal sin guardar (para que pueda presionar "Agregar"), "Guardar" continúa el alta del
  ticket descartando el archivo pendiente (mismo resultado que si nunca lo hubiera seleccionado).
- Si el input está vacío, o el archivo ya fue agregado a la grilla, el guardado continúa sin
  cambios.
- Ajuste visual: mover la grilla de adjuntos (`CONTROL_FORM_1704263`) al panel "Adjunto"
  (`CONTROL_FORM_1704291`, donde ya están el input file y "Agregar"), mostrándola solo cuando
  tiene al menos una fila cargada. Los botones "Cancelar"/"Guardar" (`CONTROL_FORM_1704264`)
  quedan separados en su propio panel, ya no agrupados junto a la grilla.

## Capabilities

### New Capabilities
- `emisionReclamo/alerta-adjunto-pendiente-guardar`: detección y aviso de archivo adjunto
  seleccionado pero no agregado a la grilla al momento de guardar el ticket.

### Modified Capabilities
(ninguna — no hay spec existente para `emisionReclamo` que cubra este comportamiento)

## Impact

- Formulario: `JK3-ADA/Forms/170421171-emisionreclamo/`.
- Evento a modificar: `guardarProcesoTicketCliente`/`validarparamentrada` en
  `eventos/170421171-FORM_SCRIPTS.js` (invocado desde `CONTROL_FORM_1704266_CLICK`) — se edita
  directo por ser evento ya existente.
- Control nuevo: un modal (vía `crear_control`, siguiendo el formato del modal "Finalizar ticket"
  de `mi-abm/detalleTicketInterno`: `CONTROL_FORM_17042327`) con sus botones "Cancelar"/"Guardar",
  y el evento de click de "Guardar" del modal (vía `crear_evento_control`).
- Reacomodo de controles (vía `mover_control`): grilla `CONTROL_FORM_1704263` hacia el panel
  "Adjunto" `CONTROL_FORM_1704291`; panel de botones `CONTROL_FORM_1704264` separado del panel que
  hoy comparte con la grilla (`CONTROL_FORM_1704292`).
- Sin cambios de esquema de base de datos.
- Sin dependencias nuevas de webservice/browser/reporte — es validación y reacomodo de UI puro
  sobre elementos ya existentes (input file, botón "Agregar", grilla de adjuntos) más un modal
  nuevo de confirmación.
