## Context

Ver proposal.md - Why. El fix original (map `ultimaConfirmacionInactividadPorTarea` +
`debeAlertarInactividad`, umbral contado desde la última confirmación en vez de `HORARIO_INICIO`) se
implementó y se verificó con Playwright, pero al probarlo contra la instancia real se confirmó que
no resolvía el criterio real: la alerta no debía poder dispararse hasta 180 minutos desde la carga
del formulario, no desde `HORARIO_INICIO` de la tarea. Implementar ese criterio real habría sido un
diseño distinto (timer de sesión en vez de timer por tarea) no cubierto por el análisis original de
este proposal.

## Goals / Non-Goals

**Goals:**
- Eliminar por completo `misTareas/alerta-inactividad-tarea-en-curso` sin dejar código muerto
  (comentado) ni referencias colgantes en otros eventos del formulario.
- No afectar `misTareas/edicion-manual-horas-tarea` ni el requirement de
  `misTareas/visor-historial-horarios-card` -- comparten archivo pero son independientes.

**Non-Goals:**
- Rehacer la alerta con el criterio real (umbral desde la carga del formulario) -- se decidió
  eliminar en vez de rehacer, no es un trabajo pendiente de este change.

## Decisions

**Alcance exacto de la eliminación:** todo lo introducido por
`misTareas/alerta-inactividad-tarea-en-curso` (feature original #7020) más lo agregado por el fix
intermedio de este change:
- `170421183-FORM_SCRIPTS.js`: bloque completo "ALERTA DE INACTIVIDAD EN TAREA EN CURSO" --
  `UMBRAL_INACTIVIDAD_TAREA_MINUTOS`, `alertaInactividadId`, `tareaConAlertaInactividadAbierta`,
  `ultimaConfirmacionInactividadPorTarea`, `iniciarTimerInactividad`, `detenerTimerInactividad`,
  `debeAlertarInactividad`, `evaluarInactividadTareaEnCurso`, `abrirModalDetenerPorInactividad`.
- `170421183-FORM_ONLOAD.js`: la llamada `iniciarTimerInactividad()`.
- `170421183-FORM_onUnload.js`: la llamada `detenerTimerInactividad()`.
- `playwright/specs/misTareas.spec.js`: el describe completo (6 tests) que cubría esta capability.

**Por qué eliminar en vez de rehacer con el criterio real:** cambiar la base del cálculo (de
"umbral desde `HORARIO_INICIO`/última confirmación por tarea" a "umbral desde la carga del
formulario, una sola vez por sesión") es un diseño distinto al analizado en este proposal, no un
ajuste menor -- el desarrollador prefirió invocar la contingencia ya prevista (eliminar) antes que
improvisar ese diseño nuevo sin pasar de nuevo por propose/design.

**Qué queda de `modal-detener`:** el modal en sí (`#modal-detener`) es compartido con el flujo de
pausa por drag&drop (`misTareas/forzar-descanso-al-finalizar-unica-tarea`) -- no se toca, solo se
elimina `abrirModalDetenerPorInactividad`, la función que lo abría específicamente desde esta
alerta.
