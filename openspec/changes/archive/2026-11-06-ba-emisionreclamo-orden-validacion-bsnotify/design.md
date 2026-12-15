## Context

`eventos/170421171-FORM_SCRIPTS.js` (formulario `170421171-emisionreclamo`) concentra toda la
lógica de guardado del reclamo en un único evento de formulario (`SCRIPT`), sin controles ni
estructura a modificar — ver proposal.md para el detalle de los tres problemas que motivan este
change. El JS sigue las convenciones de `jk3-javascript-conventions`: DOM vía jQuery, funciones
camelCase en `SCRIPT`, prohibido `alert()`/`eval()`.

## Goals / Non-Goals

**Goals:**
- Reordenar `validarparamentrada()` para validar campos obligatorios antes de evaluar el adjunto
  pendiente.
- Reemplazar cada `BSAlert(...)` del archivo por `BSNotify(mensaje, "warning")`, preservando la
  navegación post-guardado.
- Etiquetar la línea de descripción en `obtenerparametrada()`.

**Non-Goals:**
- No se rediseña el modal `#modal-adjunto-pendiente` ni se cambia el texto de ningún mensaje
  existente (ver "Fuera de alcance" en proposal.md).
- No se introduce ningún webservice/browser/reporte nuevo.

## Decisions

- **Orden de validación como cadena de early-return**: `validarparamentrada()` valida cada campo
  obligatorio en secuencia (título → descripción → categoría → cliente → usuario → tipo de
  sistema) y corta con `return false` ante el primer inválido, igual que el patrón actual; el
  único cambio es mover el bloque de `hayAdjuntoPendiente()` al final de esa cadena, no al
  principio. Se descarta validar "todo junto" y acumular errores porque el criterio de aceptación
  pide mostrar un único mensaje por vez (el primero que falla), igual que el comportamiento hoy
  vigente para los campos.
- **Navegación post-BSNotify vía `setTimeout`**: dado que `BSAlert` dispara la navegación
  (`window.location.href`) desde su callback `onClose`, y no hay evidencia confirmada en el
  proyecto de que `BSNotify` exponga un callback equivalente (no cubierto por
  `jk3-javascript-conventions`), la navegación en `guardarProcesoTicketCliente()` se dispara con
  `setTimeout(() => window.location.href = ..., <delay>)` inmediatamente después de llamar a
  `BSNotify`, con un delay suficiente para que el usuario alcance a leer el mensaje antes de
  navegar. Alternativa descartada: navegar sin delay en el mismo tick — rompería el propósito de
  mostrarle el mensaje al usuario antes de salir de la página.

## Risks / Trade-offs

- [`BSNotify` no soporta callback `onClose`, asumido en la decisión anterior] → Mitigación:
  confirmar la firma real de `BSNotify` en el proyecto (grep de su definición o de otros usos ya
  existentes en otros formularios) antes de implementar; si sí soporta un callback, usarlo en vez
  del `setTimeout` y ajustar la tarea correspondiente.
- [Un delay de `setTimeout` muy corto no da tiempo a leer el mensaje, uno muy largo retrasa
  innecesariamente la navegación] → Mitigación: usar un valor ya precedente en el proyecto si
  existe (ver mitigación anterior); si no hay precedente, usar un valor conservador (~2000ms) y
  dejarlo señalado en el código.

## Open Questions

- Firma exacta de `BSNotify` en este proyecto (parámetros soportados, si acepta callback). No
  cambia el alcance de este change ni los criterios de aceptación — el requisito es que la
  navegación post-guardado se preserve, sea cual sea el mecanismo concreto que termine usándose.
