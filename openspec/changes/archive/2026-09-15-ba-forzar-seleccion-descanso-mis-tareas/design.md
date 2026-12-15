## Context

Ver `proposal.md - Why` para la motivación. Puntos relevantes del código actual
(`170421183-misTareas`) que acotan la solución:

- El Sortable del tablero (`170421183-FORM_SCRIPTS.js`) tiene tres casos en `onEnd`: (1) sacar de
  `EN_CURSO` hacia otra columna, (2) arrastrar hacia `EN_CURSO`, (3) mover entre otras columnas. El
  caso (1) es el único relevante acá: abre `modal-detener` y, hoy, siempre oculta
  `CONTROL_FORM_17042416` ("Motivo de pausa") con `$("#CONTROL_FORM_17042416").parent().hide();`.
- El límite de tareas simultáneas en `EN_CURSO` ya se controla con una variable global
  `tareaActiva` (array), usada en `onMove` (`Array.isArray(tareaActiva) ? tareaActiva.length : 0`).
  Es la misma fuente que hoy decide si hace falta "reemplazo" al entrar a `EN_CURSO` -- se reutiliza
  el mismo criterio para decidir si la tarea que sale es la única.
- El botón "Detener" (`CONTROL_FORM_17042411_CLICK.js`) tiene dos ramas: `esDetencionPorMovimiento`
  (arrastre) y la rama `else` (pausa directa desde el botón timer-play). La rama `else` YA exige
  `#txtcodasignacionjk3` (mensaje "Debes seleccionar un motivo de descanso") y llama a
  `SET_DESCANSO_DESARROLLADOR` con `COD_ASIGNACION_JK3_PAUSA` -- es el precedente a seguir para la
  rama de arrastre, que hoy no hace ninguna de las dos cosas.
- El procedure `SET_DESCANSO_HORARIOS_DESA` ya contempla el caso: si tras cerrar el horario el
  desarrollador no tiene ninguna tarea de descanso abierta (`ESTA_DESCANSO = 0`), inserta un nuevo
  `HORARIOS_DESARROLLADORES` activo usando `COD_ASIGNACION_JK3_PAUSA`. Si ese parámetro llega `NULL`
  (como ocurre hoy en la rama de arrastre), el INSERT deja `COD_ASIGNACION_JK3` nulo -- no hace falta
  tocar el procedure, alcanza con empezar a enviarle el dato.
- Nota aparte, no relacionada con este change: `onEnd` referencia `#CONTROL_FORM_17042457`, un ID que
  no existe en `form.json` (posible control eliminado/renombrado). No se toca en este change -- se
  dejó constancia en tasks.md para no confundirlo con el control real (`CONTROL_FORM_17042416`).

## Goals / Non-Goals

**Goals:**
- Detectar, en el momento de soltar el drag (`onEnd`, caso "sacar de EN_CURSO"), si la tarea
  arrastrada era la única activa en `EN_CURSO`.
- Mostrar y exigir el selector "Motivo de pausa" solo en ese caso puntual, sin cambiar el
  comportamiento cuando queda otra tarea activa.
- Enviar la selección como `COD_ASIGNACION_JK3_PAUSA` a `SET_DESCANSO_HORARIOS_DESA`.

**Non-Goals:**
- No se rediseña el modal `modal-detener` ni se agrega un control nuevo -- se reutiliza
  `CONTROL_FORM_17042416`/`grillaselectasig`, que ya existe con ese propósito.
- No se toca `SET_DESCANSO_HORARIOS_DESA` ni ningún otro procedure -- el parámetro que necesita ya
  existe en su firma.
- No se resuelve el ID huérfano `CONTROL_FORM_17042457` -- queda anotado, no es parte de este bug.

## Decisions

- **Cómo detectar "única tarea en curso"**: se reutiliza `tareaActiva.length === 1` (mismo array
  global que ya usa `onMove` para decidir el límite de `EN_CURSO`), evaluado en `onEnd` antes de
  abrir `modal-detener`, en vez de agregar una consulta nueva al servidor. Alternativa descartada:
  volver a pedir el estado al backend (`GET_ACTUAL_HORARIOS_DES`) en ese momento -- ya se hace más
  adelante, al confirmar "Detener", así que duplicaría la llamada sin necesidad; el array en memoria
  ya refleja el tablero recién pintado.
- **Dónde exigir la selección**: la validación se agrega en `CONTROL_FORM_17042411_CLICK.js`, rama
  `esDetencionPorMovimiento`, siguiendo el mismo patrón que ya usan `notaDet` y
  `porcentajeAvanceDet` (early return + `BSNotify` si falta). Se guarda si el caso "requiere
  descanso" está activo en una variable de módulo (ej. `requiereSeleccionDescanso`, seteada en
  `onEnd` junto con `esDetencionPorMovimiento`) para no tener que recalcular `tareaActiva.length` en
  el click, que ocurre en otro tick y con el modal ya abierto.
- **Cómo mostrar/ocultar el selector**: en `onEnd`, condicionar el
  `$("#CONTROL_FORM_17042416").parent().hide()` existente a que NO sea el caso de única tarea
  activa (mostrarlo -- `.show()` -- cuando sí lo es), en vez de tocar la propiedad `REQUERIDO` del
  control vía `modificar_control`. Mantiene toda la lógica condicional en JS (consistente con cómo ya
  se decide mostrar/ocultar `#contenedor-reemplazo` en el caso "arrastrar hacia EN_CURSO"), sin
  depender de un cambio de estructura ni de `compilar_y_previsualizar` a mitad de la implementación.

## Adenda de implementación (encontrado al verificar contra DESARROLLO)

Dos gaps que este `design.md` no había previsto, encontrados al reproducir los 4 escenarios
manualmente y confirmados/resueltos con el desarrollador antes de aplicarlos:

- **Población de `grillaselectasig` en el flujo de arrastre**: la grilla "Motivo de pausa" solo se
  llenaba con datos (`WebserviceJKMT.Ejecutar('GET_ASIGNACION_DESC', ...)`) en el flujo separado del
  botón timer-play (`FORM_ONLOAD.js`), nunca en `onEnd` (flujo de arrastre). Sin esto, el selector se
  mostraba correctamente pero siempre vacío -- el desarrollador quedaba bloqueado sin nada para
  elegir. Se agregó la misma llamada a `GET_ASIGNACION_DESC` dentro de `onEnd`, condicionada a
  `requiereSeleccionDescanso`.
- **`COD_ASIGNACION_JK3_PAUSA` como string vacío rompe el webservice**: el parámetro es `INTEGER` en
  `SET_DESCANSO_HORARIOS_DESA`; enviarlo como `""` (en vez de omitirlo) cuando no se exige selección
  causaba un error de runtime del lado del servidor ("The input string '' was not in a correct
  format"), rompiendo el caso de "más de una tarea activa" (Requirement: "El selector no se exige
  cuando ya queda otra tarea activa"). Se corrigió armando el payload de forma condicional: la clave
  `COD_ASIGNACION_JK3_PAUSA` solo se agrega al objeto cuando `requiereSeleccionDescanso` es `true`.

## Risks / Trade-offs

- [`tareaActiva` podría no reflejar el estado real de la base si el tablero quedó desactualizado
  (otra pestaña movió una tarea)] → Mitigación: aceptable para este change -- el mismo riesgo ya
  existe hoy en el límite de `EN_CURSO` que usa la misma variable, y la vista ya tiene su propio
  refresco (`recargarTareas()`, `auto-refresco-mis-tareas`). Si en el futuro se detecta que esto causa
  falsos negativos (no pide descanso cuando debería), corresponde revisar el auto-refresco, no este
  change.
- [Un desarrollador con exactamente 0 tareas activas al momento de arrastrar (estado inconsistente
  previo)] → Mitigación: fuera de alcance -- ese estado ya sería un problema previo a este change; acá
  solo se cubre el caso documentado en la tarea (1 sola tarea activa).
