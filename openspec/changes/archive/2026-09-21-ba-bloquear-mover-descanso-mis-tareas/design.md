## Context

Ver `proposal.md` - Why. El handler `onEnd` del `Sortable` en
`JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` ya distingue tres casos según
columna origen/destino (CASO 1/2/3). CASO 1 (sacar de `EN_CURSO`, línea ~718) hoy trata igual
cualquier tarea, sin mirar `ES_DESCANSO`. `onMove` (línea ~687) solo se usa hoy para marcar
`requiereReemplazo` cuando se arrastra HACIA `EN_CURSO` con el límite de tareas activas alcanzado -
no hay precedente de bloqueo temprano en `onMove` para el caso de sacar de `EN_CURSO`.

## Goals / Non-Goals

**Goals:**
- Cortar el flujo de CASO 1 antes de abrir `modal-detener` cuando la tarea arrastrada es de descanso.
- Dejar la tarjeta visualmente de vuelta en `EN_CURSO`, sin cambios en backend.

**Non-Goals:**
- No decide qué pasa cuando hay más de una tarea activa además del descanso (fuera de alcance
  explícito de la tarea JKmate #6020) - la Decisión 3 abajo fija el criterio elegido para no dejarlo
  ambiguo en la implementación.
- No toca el caso de sacar una tarea de TRABAJO de `EN_CURSO` (gobernado por
  `forzar-descanso-al-finalizar-unica-tarea`, sin cambios).

## Decisions

**1. [REVISADA] Bloquear devolviendo `false` desde `onMove`, no revirtiendo dentro de `onEnd`.**
Decisión original (descartada tras probarla contra DESARROLLO): bloquear en CASO 1 de `onEnd`,
dejando que Sortable mueva el nodo real y revirtiéndolo después con
`evt.from.insertBefore(evt.item, evt.from.children[evt.oldIndex] || null)` + `actualizarContadores()`.
Se descartó porque, con `animation: 150` configurado en el `Sortable`, el evento `onAdd` (que corre
`actualizarContadores()` viendo momentáneamente `EN_CURSO` en 0 tarjetas) se dispara de forma
asincrónica respecto de `onEnd` - a veces después de que `onEnd` ya revirtió el DOM y recalculó los
contadores, pisando esa corrección. Resultado observado: la tarjeta volvía visualmente a `EN_CURSO`
y el aviso aparecía bien, pero el contador de `EN_CURSO` quedaba en 0 y el de la columna destino en 1
(invertidos), mostrando el cartel "No hay tareas asignadas" en `EN_CURSO` aun con la tarjeta ahí.
Cancelar el movimiento en `onMove` (devolviendo `false` apenas se detecta `sourceStatus === 'EN_CURSO'
&& targetStatus !== 'EN_CURSO'` y `ES_DESCANSO` verdadero) evita que Sortable persista el movimiento:
verificado contra DESARROLLO que el nodo real de la tarjeta nunca termina físicamente en la columna
destino (`domCardCount` correcto en ambas columnas tras soltar). El aviso (`BSNotify`) se muestra una
sola vez desde `onEnd`, usando un flag (`evt.dragged.dataset.descansoBloqueado`, seteado en `onMove`
y leído en `onEnd` bajo la misma llave `evt.item`/`evt.dragged` que ya usa `requiereReemplazo` en este
archivo) para distinguir "se bloqueó un intento de salida" de un click simple o un reordenamiento
normal dentro de `EN_CURSO` - el flag se resetea en cada `onMove` para que solo refleje la última
posición evaluada antes de soltar.

**1.b [Ajuste adicional] Recalcular `actualizarContadores()` en `onEnd` aun sin haber movido nada.**
Aun con el movimiento cancelado en `onMove`, se verificó contra DESARROLLO que los badges de
`EN_CURSO`/columna destino quedaban invertidos (`domCardCount` correcto, pero el texto del badge no)
- Sortable mueve el nodo real hacia la columna sobre la que pasa el mouse de forma optimista mientras
  el usuario sigue arrastrando (antes de resolver si el drop final se permite), y esa migración
  transitoria alcanza a disparar `onAdd` (que corre `actualizarContadores()` viendo el estado a mitad
  de camino) antes de que el bloqueo de `onMove` surta efecto sobre el resultado final. El DOM final
  sí queda correcto (la cancelación funciona), pero el badge de texto seteado por ese `onAdd`
  transitorio nunca se vuelve a recalcular. Se agrega `actualizarContadores()` dentro de la misma
  rama de `onEnd` que muestra el `BSNotify` (`sourceStatus === targetStatus` con
  `descansoBloqueado` verdadero) - en ese punto el DOM ya está asentado en su estado final, así que
  recalcular ahí no corre riesgo de ser pisado por un `onAdd` posterior (no hay más eventos de
  Sortable después de `onEnd` para este drag).

**2. Detectar la tarea de descanso via `window.tareasMap[idTareaArrastrada].ES_DESCANSO`.**
Es el mismo mecanismo que ya usa CASO 1 para resolver `tareaAPausar` (línea ~729), evita depender de
una segunda fuente de datos o de una llamada adicional al webservice.

**3. Si hay más de una tarea activa, el bloqueo aplica igual.**
La regla de negocio (ver proposal.md - Why) es que un descanso solo termina iniciando una tarea de
trabajo, no moviendo la tarea de descanso misma - esto no depende de cuántas tareas activas haya en
paralelo. Se documenta como decisión explícita, no como pendiente, porque la tarea JKmate #6020 deja
el criterio "a criterio de quien implemente" y cambiarlo después alteraría el comportamiento
observable ya cubierto por los escenarios de `spec.md`.

**4. [OBSOLETA tras la revisión de la Decisión 1] Revertir la tarjeta reinsertándola en `evt.from`.**
Ya no aplica: al cancelar en `onMove`, Sortable nunca mueve el nodo real, así que no hay nada que
reinsertar ni webservice que evitar - la tarjeta simplemente nunca sale de `EN_CURSO` en el DOM.

**5. Aviso con `BSNotify(mensaje, "warning")`.**
Reutiliza el patrón ya usado en el mismo archivo (ej. línea ~1057, `BSNotify("Debes ingresar un
mensaje.", "warning")`), sin introducir un mecanismo de notificación nuevo.

## Risks / Trade-offs

- [`window.tareasMap` no tiene todavía la tarea arrastrada (carga asíncrona incompleta) → `ES_DESCANSO`
  se lee `undefined`] → Se trata igual que el resto de CASO 1 ya trata ese caso hoy (fallback
  `|| null` en `tareaAPausar`): `ES_DESCANSO` ausente se interpreta como falso, mismo comportamiento
  actual (abre `modal-detener`), sin regresión nueva introducida por este change.
- [Reinsertar el nodo DOM en `evt.oldIndex` puede no coincidir pixel a pixel con la posición visual
  previa si otras tarjetas se recargaron entre medio] → Ya no aplica (ver Decisión 4 revisada):
  cancelar en `onMove` significa que la tarjeta nunca se mueve del DOM, no hay reinserción que hacer.
- [Bloquear revirtiendo en `onEnd` en vez de cancelar en `onMove`] → Descartado durante la
  implementación: verificado contra DESARROLLO que el `animation: 150` del `Sortable` hace que
  `onAdd`/`actualizarContadores()` se disparen de forma asincrónica respecto de `onEnd`, dejando los
  contadores de `EN_CURSO`/columna destino invertidos y mostrando "No hay tareas asignadas" donde no
  corresponde. Ver Decisión 1 revisada.
