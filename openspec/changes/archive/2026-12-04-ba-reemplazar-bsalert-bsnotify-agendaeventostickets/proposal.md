**Tarea JKmate:** #7117 -- Reemplazar bsAlert por bsNotify al guardar/actualizar evento en agendaEventosTickets

## Why

En el ABM de `agendaEventoTickets`, tanto al crear un evento nuevo como al actualizar uno existente
se muestra el mensaje de éxito ("Evento guardado exitosamente" / "Evento actualizado exitosamente")
con `BSAlert()`, un modal bloqueante que el usuario debe cerrar manualmente. Para un mensaje
puramente informativo de éxito, una notificación no bloqueante (`BSNotify()`) es más apropiada y no
interrumpe el flujo del usuario en ninguno de los dos casos.

## What Changes

- En el evento de guardado del formulario (`eventos/170421186-FORM_SCRIPTS.js`, handler de
  `#btnGuardarEvento`), reemplazar la llamada a `BSAlert(...)` por `BSNotify(...)` tanto para el
  mensaje de alta ("Evento guardado exitosamente") como para el de actualización ("Evento
  actualizado exitosamente"), manteniendo el mismo texto en ambos casos.
- No se modifica ningún otro mensaje de error/confirmación del formulario.

## Capabilities

### New Capabilities
- `agendaEventoTickets/notificacion-no-bloqueante-actualizacion-evento`: al guardar un evento
  (alta o actualización), el feedback de éxito se muestra como notificación no bloqueante
  (`BSNotify`) en vez de modal bloqueante (`BSAlert`).

### Modified Capabilities
(ninguna — no hay spec existente sobre este mensaje de confirmación)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`,
  línea ~683, dentro del handler `$('#btnGuardarEvento').on('click', ...)` → callback de
  `guardarAsistentesEvento`.
- **Tools MCP**: ninguna — es un evento de formulario ya existente, se edita directo el `.js` en
  `eventos/` (regla del repo: solo para eventos ya existentes). Requiere igualmente
  `compilar_y_previsualizar` después del cambio.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — `BSNotify()` ya es parte de la API cliente estándar
  (`skills/api/api-mensajes.md`), no requiere linkear webservice/browser/reporte.
