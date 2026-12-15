## Context

Tres formularios (`detalleTicket`, `detalleTicketInterno`, `emisionreclamo`) todavía implementan
el patrón viejo de "Adjuntar archivo" (botón "Agregar" explícito que dispara la subida). `misTareas`
ya migró ese mismo flujo a un patrón de upload automático (clase `jkmt-dropzone-file` en el input
file, sin botón) y es la referencia a replicar — ver proposal.md para el detalle completo de
controles/paneles por formulario.

Este cambio es transversal a 3 formularios con la misma forma pero distinta complejidad por caso:
`detalleTicket`/`detalleTicketInterno` son estructuralmente casi idénticos entre sí (modal), y
`emisionreclamo` es el caso más complejo porque además elimina un modal de confirmación
(`modal-adjunto-pendiente`) cuya razón de ser (adjunto "pendiente de agregar") desaparece con el
upload automático.

## Goals / Non-Goals

**Goals:**
- Mismo patrón visual/funcional que `misTareas` en los 3 formularios: sin botón "Agregar", upload
  automático al seleccionar archivo, tamaño de modal reducido donde aplica.
- Preservar el comportamiento de negocio actual del webservice que persiste el adjunto (no se
  toca el backend, solo el disparador).

**Non-Goals:**
- No se migra `misTareas` (ya está en el estado deseado, es la referencia).
- No se cambia la lógica de validación de formato/tamaño de archivo del lado del webservice.
- No se rediseñan los modales "Todos los adjuntos" (carousel) ni "Eliminar adjunto".

## Decisions

- **Reutilizar el evento de cambio del input, no inventar uno nuevo**: antes de tocar cada
  formulario, inspeccionar con `obtener_estado_formulario`/lectura de `eventos/` cuál es el
  evento real que dispara la subida automática en `misTareas` sobre `INPUT_ADJ`
  (`17042423`) — el catálogo de eventos de JK3 para un `INPUT FILE` puede exponerlo como
  `onChange`, `CLICK` u otro nombre según `listar_catalogo_eventos`. Replicar ese mismo tipo de
  evento en `SUBIR_ADJUNTO`/`SUBIR_ADJUNTOS`/`CONTROL_FORM_1704259`, migrando ahí la llamada a
  `WebserviceJKMT.Ejecutar` que hoy vive en el handler de click de cada botón "Agregar" (en vez de
  rediseñar el mecanismo de subida).
- **Eliminar controles y paneles con las tools MCP de estructura, no editar `form.json`/
  `form.html` a mano**: `eliminar_control` para los botones "Agregar" (`BTN_AGREGAR_AD`,
  `BTN_AGREGAR_ADJ`) y paneles que queden vacíos (`#1704293` en `detalleTicket`, `#1704291` en
  `emisionreclamo`); `modificar_control` para tamaño de modal (`modal-lg` → `modal-md`), clases
  (`jkmt-dropzone-file`) y `RESPONSIVE`; `mover_control` para reubicar input/grilla a su panel
  final. Después de cada tanda, `compilar_y_previsualizar` antes de seguir.
- **`emisionreclamo`: retirar el modal `modal-adjunto-pendiente` en vez de reescribir su mensaje**:
  se evaluó ajustar el texto del modal para un escenario que ya no puede ocurrir (archivo
  seleccionado sin "agregar"), pero como el upload pasa a ser automático ese estado deja de
  existir estructuralmente — mantener el modal "vacío" de propósito sería un control muerto.
  Se opta por eliminar el modal y el evento que lo dispara (`eliminar_control` sobre
  `170772643` y el evento de `CONTROL_FORM_1704266_CLICK` que hoy lo abre), dejando que
  `CONTROL_FORM_1704266_CLICK` dispare el alta directamente.
- **Orden de implementación sugerido**: `detalleTicket` → `detalleTicketInterno` (mismo patrón,
  sirve de validación del enfoque antes del caso más delicado) → `emisionreclamo` (el que además
  retira el modal de confirmación y cambia el layout general del panel).

## Risks / Trade-offs

- [Riesgo] El nombre/tipo exacto del evento de "selección de archivo" en el catálogo JK3 no está
  confirmado en este documento (no se inspeccionó el VFS en la etapa de planificación) →
  Mitigación: primer paso de `tasks.md` es inspeccionar el evento real de `INPUT_ADJ` en
  `misTareas` antes de tocar los otros 3 formularios, para no asumir un nombre de evento
  incorrecto.
- [Riesgo] En `emisionreclamo`, clientes que tengan flujos o soporte documentado que mencionen el
  botón "Agregar" o el modal de adjunto pendiente quedarían desactualizados → Mitigación: alcance
  de este change es solo el formulario; actualizar documentación de HelpDesk del formulario queda
  fuera de esta tarea (se puede pedir aparte con `jkmate-documentar-ficha` si corresponde).
- [Riesgo] `emisionreclamo` es del lado del cliente (login en :19090) — un error ahí es más
  visible/sensible que uno en un formulario interno → Mitigación: testing manual explícito con el
  doble login (`PRUEBASTICKET`/`1`) antes de dar la tarea por terminada (ver tasks.md).
