## Context

`abm/misTareas` abre varios modales Bootstrap anidados a partir de `#modal-detalle-tarea`
(`#modal-adjuntar-archivos-tarea`, `#modal-editar-desc`, `#modal-derivar`, `#modal-agenda-tarea`) y,
por otro camino, `modal-tareas-columna` puede abrir ese mismo `#modal-detalle-tarea` desde
`GRID_TAREAS_COLUMNA`. Bootstrap asigna a todo `.modal` y a su `.modal-backdrop` el mismo z-index
base (1050 en Bootstrap 4/5); cuando dos modales están abiertos a la vez, el que quede arriba lo
decide el orden en que sus elementos fueron insertados en el DOM (a igual z-index, gana el último
insertado), no un valor de z-index distinto por modal. El formulario hoy pelea contra ese mecanismo
fijando z-index explícitos por modal en CSS, lo que rompe cuando el modal insertado después (por
orden real de apertura) tiene un z-index menor al de uno insertado antes.

Ver proposal.md - Why/What Changes para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Que el orden visual de apilamiento surja del orden real de apertura/inserción en el DOM, sin
  z-index custom por modal.
- Cubrir los cinco pares de modales ya identificados (los cuatro sub-modales de
  `#modal-detalle-tarea` más `modal-tareas-columna` → `#modal-detalle-tarea`).
- Disparar `recargarTareas()` tras un guardado exitoso de adjunto o de edición de dato de tarea,
  reutilizando el mismo guard de "no interrumpir edición en curso" que ya tiene el polling.

**Non-Goals:**
- No se rediseña el flujo visual/UX de ningún modal (confirmado como fuera de alcance en la
  proposal).
- No se toca el refresco manual (botón) ni el polling de 5 minutos ya existentes, salvo para
  agregarles disparadores nuevos.
- No se generaliza la solución a otros formularios del repo — queda acotada a `abm/misTareas`.

## Decisions

### Quitar z-index custom y apoyarse en el orden de inserción del DOM
Eliminar las reglas de CSS que fijan z-index explícito a `#modal-detalle-tarea`,
`#modal-adjuntar-archivos-tarea`, `#modal-editar-desc`, `#modal-derivar`, `#modal-agenda-tarea` y
`modal-tareas-columna`. Con todos los modales en el z-index por defecto de Bootstrap, el último
modal insertado en el DOM (y por lo tanto el último `.modal-backdrop` agregado) queda visualmente
arriba de forma automática, sin mantenimiento manual de números de z-index.

Alternativa descartada: mantener z-index custom pero recalcular dinámicamente el valor al abrir cada
modal (ej. `zIndexBase + profundidadDeAnidado`). Se descarta porque sigue siendo un mecanismo
paralelo al de Bootstrap que hay que mantener a mano cada vez que se agregue un sub-modal nuevo —
exactamente el problema que esta propuesta busca eliminar.

### Verificar el punto de apertura real de cada sub-modal
Antes de tocar CSS, confirmar en el JS de cada sub-modal que el `.modal('show')` (o equivalente) se
dispara siempre después de que el modal padre ya está insertado/mostrado (evento `shown.bs.modal`
del padre, o al menos después de su `.modal('show')`), para que el orden de inserción en el DOM
coincida con el orden visual esperado. Si algún sub-modal hoy se pre-renderiza oculto en el DOM
antes de que se abra el padre (patrón común en Bootstrap para formularios estáticos), ese orden de
inserción estático no refleja el orden de apertura — en ese caso, mover el modal al final del
`<body>` (`$('#modal-x').appendTo('body')`) en el momento de abrirlo, antes de llamar
`.modal('show')`, para que el DOM refleje el orden real de apertura.

### Reusar `recargarTareas()` como único punto de refresco
Los nuevos disparadores (alta de adjunto, edición de dato de tarea) llaman a la misma
`recargarTareas()` que ya usan el botón manual y el polling (`misTareas/actualizacion-automatica-listado`),
en vez de implementar un repintado parcial del tablero. Mantiene una sola función responsable de
reflejar el estado del tablero y reutiliza el guard existente de "no interrumpir edición en curso"
sin duplicarlo.

Alternativa descartada: repintar solo la tarjeta de la tarea modificada en vez de recargar todo el
tablero. Se descarta por alcance — el guard y la función de recarga completa ya existen y son
suficientes para el volumen de datos de este tablero; optimizar a un repintado parcial queda fuera
del pedido de la tarea #6647.

## Risks / Trade-offs

- [Quitar z-index custom podría exponer un sub-modal que hoy se abre antes de que termine de montar
  su padre] → Mitigation: validar manualmente (mediante `compilar_y_previsualizar` + inspección en
  navegador) cada uno de los cinco pares de modales después del cambio, no solo el caso feliz de
  apertura secuencial.
  Riesgo confirmado en vivo durante la implementación, dos veces: (1) `$('#modal-x').appendTo('body')`
  resuelve el par puntual pero salta por delante de TODO lo demás en `<body>` (otros sub-modales,
  el modal global de BSAlert/BSConfirm de site.js) — se corrigió usando `insertAfter(...)` acotado
  entre cada par en vez de `appendTo('body')`. (2) El conjunto de controles que dependen
  implícitamente del orden estático frente a `#modal-detalle-tarea` es más amplio que los cinco
  pares identificados acá: `#modal-agregar-tarea` (edición de datos de la tarea, abierto desde
  `#btn-editar-informacion` dentro del detalle) también lo necesitó y no tenía z-index propio antes
  de este change — agregado con el mismo patrón. No se encontraron más casos rotos tras verificación
  en vivo del desarrollador (incluyendo `#modal-asignar-ticket`), pero el mecanismo de fondo
  (cualquier control sin z-index propio que dependía del orden estático relativo a los modales
  tocados acá) queda como advertencia para quien retome este formulario.
- [Disparar `recargarTareas()` en más puntos aumenta la frecuencia de llamadas a
  `GET_ASIGNACION_DESARROLLADORES`] → Mitigation: los disparadores nuevos solo corren tras un
  guardado exitoso (acción explícita del usuario), no en un timer adicional — la frecuencia queda
  acotada por la cantidad de guardados reales, no por polling.
