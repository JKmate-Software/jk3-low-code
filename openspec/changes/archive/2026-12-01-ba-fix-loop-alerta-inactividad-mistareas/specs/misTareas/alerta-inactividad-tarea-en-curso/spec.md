## REMOVED Requirements

**Motivo (aplica a los 3 requirements de esta capability):** el comportamiento no podía corregirse
de forma confiable con el análisis disponible en este change (ver proposal.md - Why, design.md -
Decisions) -- el criterio real de aceptación (umbral contado desde la carga del formulario, no desde
`HORARIO_INICIO` de la tarea) implicaba un diseño distinto al del feature original. El desarrollador
decidió eliminar la capability completa en vez de rehacerla.

El formulario `170421183-misTareas` ya NO dispara ningún `BSConfirm` de inactividad para tareas
`EN_CURSO`, sin importar cuánto tiempo lleven activas. El timer (`iniciarTimerInactividad`/
`detenerTimerInactividad`, en `onLoad`/`onUnload`) y la función de evaluación
(`evaluarInactividadTareaEnCurso`) fueron eliminados por completo, junto con los flujos de respuesta
"Sí"/"No" del `BSConfirm`.

### Requirement: Alerta de confirmación sobre una tarea en curso sin pausar

### Requirement: Responder "Sí" no modifica la tarea

### Requirement: Responder "No" pausa la tarea reutilizando el flujo de motivo de descanso
