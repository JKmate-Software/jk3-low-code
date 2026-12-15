## Context

`abm/pruebaAdjuntos` (170421180) hoy tiene un chat de prueba (`CHAT_PRUEBA`) y una vista de
notificaciones reales (`?testNotificacion`), ambos descartables (ver proposal.md - Why / Impact).
Se vacía el formulario y se arma desde cero un prototipo de recorte de avatar. Por convención del
IDE JK3 (`jk3-javascript-conventions`), están **prohibidas las librerías/CDN externas** — todo el
recorte/zoom/arrastre debe resolverse con JS + `<canvas>` nativo, DOM manipulado solo con jQuery.

## Goals / Non-Goals

**Goals:**
- Validar la interacción de carga + encuadre + zoom + recorte circular de un avatar, 100%
  client-side, reutilizable como referencia para un formulario real futuro.
- Mantener el prototipo autocontenido en los eventos de `abm/pruebaAdjuntos`, sin tocar backend.

**Non-Goals:**
- No se resuelve la persistencia final del avatar (tabla, columna, endpoint de subida) — eso queda
  para una tarea/ticket futuro que lleve el prototipo a un formulario real.
- No se evalúa compresión/formato final de la imagen (JPEG/WebP, límites de tamaño) — el prototipo
  trabaja la imagen tal cual la entrega el input file, solo para validar UX.

## Decisions

- **Sin librería de crop/zoom (ej. Cropper.js) vía CDN**: la convención JS de JK3 prohíbe
  CDN/librerías externas. Se implementa con `<input type="file">` + `<canvas>` nativo: la imagen
  cargada se dibuja en un canvas cuadrado, el drag se resuelve con eventos de mouse/touch sobre el
  canvas (offset X/Y en estado JS) y el zoom con un `<input type="range">` que escala el
  `drawImage` en cada repintado. El círculo de previsualización es un overlay CSS
  (`border-radius: 50%` recortando visualmente el cuadrado) encima del propio canvas, no un
  segundo canvas — evita duplicar el recorte real.
  - Alternativa descartada: Cropper.js por CDN — más rápido de prototipar pero viola la
    prohibición de CDN/librerías externas del repo.
- **Un solo evento de control para toda la lógica de la modal**: la función de recorte
  (`perfilFotoRecortar`, declarada en `SCRIPT`) centraliza drag/zoom/recorte; los handlers de
  click/change/input de la modal (`CLICK` del avatar, `CHANGE` del input file, `INPUT` del
  slider de zoom) solo llaman funciones de `SCRIPT`, sin lógica inline — según la convención de
  "eventos solo llaman funciones".
- **Naming**: controles nuevos con prefijo `PERFIL_` (no es un Frame, así que no aplica el
  prefijo `FRAME_[NOMBRE]_`) — ej. `PERFIL_FOTO` (opción/avatar clickeable), `PERFIL_MODAL_FOTO`
  (modal), `PERFIL_FOTO_INPUT` (input file), `PERFIL_FOTO_CANVAS`, `PERFIL_FOTO_ZOOM` (slider).
- **Recorte final**: al confirmar, se dibuja el estado actual (offset + zoom) en un canvas
  temporal cuadrado off-screen y se exporta con `canvas.toDataURL()`; ese dataURL reemplaza el
  `src` del avatar de la pantalla principal. No hay llamada a `WebserviceJKMT.Ejecutar()` ni
  `WebapiJKMT.llamada()` en ningún punto del flujo.

## Risks / Trade-offs

- [Canvas nativo para drag/zoom es más trabajo que una librería dedicada] → Aceptable: es un
  prototipo acotado a una sola interacción (avatar circular 1:1), no un editor de imágenes
  general.
- [Eliminar `CHAT_PRUEBA` y la vista de notificaciones reales borra funcionalidad ya usada para
  pruebas manuales del equipo] → Mitigado: confirmado explícitamente con el desarrollador antes de
  planificar (ver proposal.md - Impact); ambas quedan documentadas como `REMOVED Requirements` en
  este change para que el historial de specs no se pierda.
- [Comportamiento de touch/drag en dispositivos móviles puede diferir del mouse] → Fuera de
  alcance validar touch exhaustivamente en esta tarea (prototipo visual, no funcionalidad final);
  si surge como bloqueante se resuelve en el formulario real.

## Migration Plan

No aplica — no hay datos ni usuarios productivos dependientes de `abm/pruebaAdjuntos`. El vaciado
y la recreación se hacen directo con las tools MCP de estructura (`eliminar_control`,
`crear_control`, `crear_evento_formulario`/`crear_evento_control`) seguidas de
`compilar_y_previsualizar`.
