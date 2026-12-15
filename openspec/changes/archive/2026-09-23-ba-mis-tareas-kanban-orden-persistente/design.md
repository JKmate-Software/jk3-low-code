## Context

Ver `proposal.md` -- Why/What Changes para la motivación completa. Este documento cubre solo las decisiones
técnicas necesarias para implementarla.

Puntos de partida ya verificados contra la base real (no repetir la verificación):
- `ASIGNACION_JK3` no tiene columna de orden manual hoy.
- `GET_ASIGNACION_DESARROLLADORES`, `SET_ASIGNACION_JK3`, `SET_TAREA_HORARIOS_DESA`, `CAMBIAR_ESTADO_ASIGNACION`
  y `UDP_ASIGNACION_JK3` existen y su DDL real coincide con lo citado en `proposal.md` -- Impact.
- **Corrección post-revert (2026-09-22):** `SET_INI_ASIGNACION` también existe, pero se verificó (grep sobre
  `eventos/*.js` de `170421183-misTareas`) que ningún evento de este formulario lo invoca -- es código muerto
  para este flujo. El procedure que realmente fija `ESTADO_ASIGNACION = 'INICIADA'` al **entrar** a `EN_CURSO`
  (reanudar una tarea pausada, o reemplazar la tarea en curso por otra) es `SET_TAREA_HORARIOS_DESA`, invocado
  desde el modal "Iniciar tarea" (`CONTROL_FORM_17042406_CLICK`). Una versión anterior de este change asumió
  lo contrario y se revirtió por eso (`db-scripts/misTareas/aplicados/20260922-revertir-orden-kanban-asignacion.sql`).
- **Mapa real del tablero (6 columnas, no 5):** `POR INICIAR`, `INICIADA`, `REABIERTO`, `EN_CURSO`,
  `FINALIZA DESARROLLO`, `FINALIZADA` (ver `form.html`). `INICIADA` y `EN_CURSO` son dos columnas **visuales**
  distintas que comparten el mismo `ESTADO_ASIGNACION = 'INICIADA'` real -- se diferencian solo por si la
  tarea tiene una fila abierta en `HORARIOS_DESARROLLADORES` (`ES_ACTUAL`), algo que el `ORDER BY` existente ya
  resuelve sin cambios. El handler `onEnd` de `170421183-FORM_SCRIPTS.js` (línea ~887) tiene 4 ramas con
  procedures de persistencia distintos:
  - Reorder dentro de la misma columna: sin persistencia hoy (se agrega en este change).
  - Movimiento directo entre columnas que no toca `EN_CURSO`: `cambiarEstadoTarea()` → `CAMBIAR_ESTADO_ASIGNACION`
    (cubierto por Decisión 3).
  - Arrastrar **hacia** `EN_CURSO`: abre el modal "Iniciar tarea" → `SET_TAREA_HORARIOS_DESA` (cubierto).
  - Arrastrar **desde** `EN_CURSO` hacia otra columna: abre el modal "Detener" → `SET_DESCANSO_HORARIOS_DESA`.
    Además existe un botón de pausa sin drag (`timer-play-btn`) → `SET_DESCANSO_DESARROLLADOR`. **Ninguno de
    estos dos procedures se toca en este change** -- ver Non-Goals y `spec.md` -- "Fuera de alcance".
- La familia de procedures que rodea `ASIGNACION_JK3` (`SET_INI_ASIGNACION`, `SET_ASIGNACION_JK3`,
  `SET_TAREA_HORARIOS_DESA`, `CAMBIAR_ESTADO_ASIGNACION`, `UDP_ASIGNACION_JK3`) es código legacy que **no** sigue la convención general de
  `convenciones-jkmate:firebird-conventions` (prefijo `PROC_*`, contrato `RESULTADO SMALLINT` +
  `MENSAJE_ERROR VARCHAR(500)`): usa nombres sin prefijo estandarizado y el contrato local
  `RESULTADO INTEGER` + `MENSAJE VARCHAR(300)`.
- El frontend (`170421183-FORM_SCRIPTS.js`) ya implementa `carga-progresiva-tablero-kanban` (paginación por
  columna vía `window.kanbanPaginacion[estadoBD]`, con `window.tareasMap` como índice completo por
  `COD_ASIGNACION_JK3`) y `bloqueo-mover-descanso-activo` (handler `onEnd` de `Sortable` que bloquea el
  movimiento de una tarea de descanso activa antes de cualquier persistencia).

## Goals / Non-Goals

**Goals:**
- Definir el algoritmo de reindexado contiguo de `ORDEN_KANBAN` por columna.
- Definir dónde vive cada pieza de lógica (procedure nuevo vs. extensión de los 4 procedures existentes
  identificados en la exploración).
- Definir cómo el frontend calcula la posición de destino sin romperse con la paginación de
  `carga-progresiva-tablero-kanban`.
- Definir el plan de migración de BD sin necesidad de backfill por INSERT.

**Non-Goals:**
- No se introduce gap-based ordering (huecos tipo 1000/2000/3000) -- ya descartado en la exploración.
- No se toca `UDP_ASIGNACION_JK3` ni la lógica de `ES_ACTUAL`/`GET_ACTUAL_HORARIOS_DES`.
- No se toca el ordenamiento de la sección Archivados.
- No se asigna `ORDEN_KANBAN` al pausar la tarea en curso, ni por drag (`SET_DESCANSO_HORARIOS_DESA`, modal
  "Detener") ni por el botón de timer sin drag (`SET_DESCANSO_DESARROLLADOR`) -- decisión explícita tomada con
  el desarrollador tras descubrir que estos son los procedures reales de esa transición (ver Non-Goal arriba y
  `spec.md` -- "Fuera de alcance"). Queda para un change de seguimiento.
- No se resuelve acá el naming/contrato "ideal" según `firebird-conventions` en abstracto -- se decide en base a
  consistencia con la familia de procedures que este change extiende (ver Decisión 1).

## Decisions

### Decisión 1 -- Naming y contrato de retorno del procedure nuevo: seguir el patrón local, no el genérico

`SET_ORDEN_KANBAN_ASIGNACION` (27 caracteres, dentro del límite de 31) en vez de un nombre con prefijo
`PROC_INS_`/`PROC_VAL_` como pediría `firebird-conventions` en abstracto, y contrato
`RESULTADO INTEGER` + `MENSAJE VARCHAR(300)` en vez de `RESULTADO SMALLINT` + `MENSAJE_ERROR VARCHAR(500)`.

**Por qué:** este procedure se invoca desde el mismo handler `onEnd` de `Sortable` que ya usa
`CAMBIAR_ESTADO_ASIGNACION` (drag & drop), y comparte contrato con `SET_TAREA_HORARIOS_DESA` (el otro
procedure que este mismo change extiende, invocado desde el modal "Iniciar tarea" del mismo formulario) --
ambos ya legacy y ambos con el contrato local. Introducir un contrato distinto para el procedure nuevo
obligaría a `170421183-FORM_SCRIPTS.js` a manejar dos formas distintas de éxito/error para llamadas hermanas
del mismo flujo de gestión del tablero Kanban, sin ningún beneficio real: el
resto de la familia `*_ASIGNACION_JK3`/`*_ASIGNACION` no va a migrarse a la convención general como parte de
este change (fuera de alcance). Se prioriza consistencia local sobre la convención genérica.

**Alternativa considerada:** nombrar `PROC_INS_ORDEN_KANBAN` con contrato `RESULTADO SMALLINT`/
`MENSAJE_ERROR VARCHAR(500)` siguiendo `firebird-conventions` al pie de la letra -- descartada por la
inconsistencia de contrato dentro del mismo flujo de UI mencionada arriba.

### Decisión 2 -- Algoritmo de reindexado contiguo (con materialización perezosa de columnas sin tocar)

`ORDEN_KANBAN` nace `NULL` para toda fila existente (sin backfill, ver Decisión 4). El reindexado contiguo
real solo puede aplicarse sobre filas que ya tienen `ORDEN_KANBAN` numérico -- una columna que nunca fue
tocada por este change tiene todas sus filas en `NULL` y no hay "rango afectado" que reindexar todavía.

Regla operativa para cualquier procedure que escriba `ORDEN_KANBAN` (`SET_ORDEN_KANBAN_ASIGNACION`,
`SET_TAREA_HORARIOS_DESA`, `SET_ASIGNACION_JK3`):
1. Si la columna destino ya tiene al menos una fila con `ORDEN_KANBAN` no nulo, reindexar solo el rango
   contiguo entre la posición vieja y la nueva (o, para alta/primera-posición, solo correr +1 el `ORDEN_KANBAN`
   de las filas con valor menor o igual al que va a ocupar la fila insertada).
2. Si la columna destino tiene todas sus filas en `ORDEN_KANBAN NULL` (primera vez que se toca esa columna),
   materializar de una sola vez un `ORDEN_KANBAN` contiguo para **todas** las filas de esa columna, en el orden
   "natural" (`ES_ACTUAL` cuando aplica, `FECHA_COMPROMISO` ascendente `NULLS LAST`, `PRIORIDAD` descendente
   `NULLS LAST`, `FECHA_HORA_CREA` descendente -- ver Decisión 6, criterio corregido post-prueba manual), y
   recién ahí aplicar el movimiento solicitado sobre ese conjunto ya materializado.

Esto evita mezclar filas `NULL` y numéricas dentro de una misma columna en el momento de reindexar (un `NULL`
no tiene una posición relativa clara frente a un entero), sin necesitar backfill previo.

Implementación: un `FOR SELECT ... ORDER BY ... DO` con un contador local sobre el conjunto acotado a
reindexar (nunca la tabla completa) es aceptable pese a la preferencia general por lógica set-based -- el
conjunto está acotado a las tareas de un desarrollador en una columna (decenas, no miles), no es una ruta
sensible a performance.

### Decisión 3 -- `SET_ORDEN_KANBAN_ASIGNACION` delega el cambio de estado en `CAMBIAR_ESTADO_ASIGNACION`

Cuando el drag mueve una tarjeta a otra columna, `SET_ORDEN_KANBAN_ASIGNACION` **no** duplica el `UPDATE
ESTADO_ASIGNACION` -- invoca a `CAMBIAR_ESTADO_ASIGNACION` (misma transacción) para aplicar el cambio de
estado, y recién con el `ESTADO_ASIGNACION` resultante (que puede no ser el pedido: `CAMBIAR_ESTADO_ASIGNACION`
fuerza `FINALIZADA` si `AVANCE >= 100` sin importar `P_NUEVO_ESTADO`) calcula la columna real donde reindexar y
asignar posición.

**Por qué:** evita divergencia futura entre las dos rutas de cambio de estado (si alguien corrige la lógica de
`AVANCE >= 100` en `CAMBIAR_ESTADO_ASIGNACION`, `SET_ORDEN_KANBAN_ASIGNACION` la hereda automáticamente en vez
de quedar con una copia desactualizada). Si la fila termina en `FINALIZADA` en vez del estado pedido por el
drag, la posición se calcula contra la columna `FINALIZADA` real, no contra la que el usuario visualmente
soltó la tarjeta -- el frontend debe recargar esa tarjeta a su columna real si difiere (ver riesgo abajo).

### Decisión 4 -- Migración de BD sin backfill por INSERT

`ORDEN_KANBAN` se agrega `NULL`able y no se ejecuta ningún `UPDATE`/`INSERT` masivo de backfill. El `ORDER BY`
de `GET_ASIGNACION_DESARROLLADORES` usa `ORDEN_KANBAN ASC NULLS LAST`: las filas nunca tocadas (`NULL`) quedan
después de cualquier fila con orden manual explícito dentro de la misma columna, y entre sí mantienen el
desempate ya existente (`FECHA_HORA_CREA`). La materialización de la Decisión 2 hace que, en la práctica, una
columna quede completamente poblada la primera vez que alguna de sus tarjetas se mueve.

**Alternativa considerada:** backfill inicial asignando `ORDEN_KANBAN` a todas las filas existentes según el
orden actual -- descartado porque es un `UPDATE` masivo innecesario (regla de "sin INSERT/DDL directo" no
aplica a `UPDATE`, pero de todas formas es complejidad evitable) cuando `NULLS LAST` + materialización perezosa
logra el mismo resultado observable sin tocar filas que nadie movió.

### Decisión 5 -- Punto de integración en el frontend: extender el `onEnd` existente, solo en 2 de sus 4 ramas

La persistencia de posición se agrega al handler `onEnd` de `Sortable` únicamente en dos de sus ramas: (a) el
reorder dentro de la misma columna (`sourceStatus === targetStatus`, hoy no hace nada salvo el chequeo de
`bloqueo-mover-descanso-activo`) y (b) el movimiento directo entre columnas que no toca `EN_CURSO` (rama que
ya llama a `cambiarEstadoTarea()`). Las otras dos ramas (`EN_CURSO` como destino u origen) NO se tocan: la de
destino ya queda cubierta a nivel de BD por `SET_TAREA_HORARIOS_DESA` (no necesita cambio de frontend, la
posición 0 es automática); la de origen es la que queda fuera de alcance (Non-Goal). En ambas ramas tocadas,
la llamada a `SET_ORDEN_KANBAN_ASIGNACION` va **después** de la verificación de
`bloqueo-mover-descanso-activo` (si el movimiento se bloquea, no se persiste nada, como ya exige esa
capability). El índice de destino se calcula resolviendo `evt.to`/`evt.newIndex` contra el orden lógico
completo de la columna destino en `window.tareasMap` (filtrando por `ESTADO_ASIGNACION` de esa columna), no
contra `evt.to.children` del DOM, para no romperse cuando la columna destino tiene lotes de
`carga-progresiva-tablero-kanban` todavía sin renderizar.

**Riesgo relacionado:** ver "Risks / Trade-offs" -- el orden de ejecución entre este handler y los de `onAdd`/
`onRemove` que mantiene `window.kanbanPaginacion` (de `carga-progresiva-tablero-kanban`) debe verificarse en
tasks.md antes de dar el frontend por terminado.

### Decisión 6 -- Corrección post-prueba manual: el orden manual domina sobre PRIORIDAD, y alta nueva se posiciona por fecha de compromiso/prioridad

Al probar el change manualmente, el desarrollador detectó que reordenar tarjetas de distinta `PRIORIDAD` no
tenía ningún efecto visible: la jerarquía original de `GET_ASIGNACION_DESARROLLADORES` ponía `PRIORIDAD`
(ascendente) **antes** que `ORDEN_KANBAN`, así que dos tarjetas de prioridad distinta nunca llegaban a
desempatar por el orden manual. Jerarquía corregida (confirmada con el desarrollador), de mayor a menor
precedencia dentro de cada `ESTADO_ASIGNACION`:
1. `ORDEN_KANBAN` ascendente, `NULLS LAST` (orden manual -- domina siempre que exista).
2. `FECHA_COMPROMISO` ascendente, `NULLS LAST` (más próxima primero; sin fecha, al final).
3. `PRIORIDAD` descendente, `NULLS LAST` (Crítica/Urgente primero -- **invertido** respecto al criterio
   original ascendente, decisión explícita del desarrollador).
4. Desempate existente por fecha de creación (sin cambios).

Consecuencia directa: una tarea nueva (`SET_ASIGNACION_JK3`) deja de insertarse siempre en la posición 0
absoluta -- eso era lo que hacía que el orden "pareciera" funcionar solo para tarjetas nuevas (siempre
saltaban al frente) y nunca para el reorden manual de las existentes (bloqueado por `PRIORIDAD` en la
jerarquía vieja). Ahora se ubica comparando su `FECHA_COMPROMISO`/`PRIORIDAD` contra las tarjetas ya
existentes en `POR INICIAR` de ese desarrollador, recorridas en su `ORDEN_KANBAN` **actual** (nunca se
reordenan entre sí, solo se calcula dónde entra la nueva) -- mismo criterio de comparación que la Decisión 6,
punto 2 y 3. Reanudar/reemplazar la tarea en curso (`SET_TAREA_HORARIOS_DESA`) queda **sin cambios**: sigue
yendo siempre primera en `INICIADA` (decisión explícita del desarrollador -- es una acción de "poner esto en
foco ahora", no una inserción de cola).

La materialización perezosa (Decisión 2) en los tres procedures que escriben `ORDEN_KANBAN` también se
actualiza para usar este mismo criterio "natural" (puntos 2 y 3), reemplazando el criterio viejo
(`PRIORIDAD` ascendente) -- así el orden de una columna nunca tocada ya nace consistente con esta jerarquía.

**Segundo script de BD:** el primer script (`db-scripts/misTareas/aplicados/20260923-orden-kanban-asignacion.sql`)
ya estaba aplicado cuando se detectó esto -- la corrección va en un script nuevo
(`db-scripts/misTareas/pendientes/20260923-orden-kanban-jerarquia-fecha-prioridad.sql`), no se edita el ya
aplicado.

## Risks / Trade-offs

- **[Riesgo] La advertencia original de la tarea #6092 sobre "otra tarea en curso" tocando estos mismos
  procedures no se pudo descartar del todo** → Mitigación: el script de BD queda en
  `db-scripts/misTareas/pendientes/` condicionado a confirmación explícita del desarrollador antes de
  aplicarse (ya reflejado en `proposal.md` -- Impact).
- **[Riesgo] `SET_TAREA_HORARIOS_DESA`, `SET_ASIGNACION_JK3` y `CAMBIAR_ESTADO_ASIGNACION` pueden tener
  consumidores fuera de `170421183-misTareas`** → Mitigación: ya verificado -- `SET_TAREA_HORARIOS_DESA` lo
  usa también `abm/control_horarios_desarrolladores` (riesgo bajo/medio, ver `proposal.md` -- Impact).
- **[Riesgo] Cuando `SET_ORDEN_KANBAN_ASIGNACION` termina en `FINALIZADA` en vez del estado pedido por el drag
  (por `AVANCE >= 100`), la tarjeta soltada visualmente en una columna puede no coincidir con su columna real**
  → Mitigación: el procedure devuelve el `ESTADO_ASIGNACION` efectivo resultante; el frontend debe usarlo para
  recolocar la tarjeta en la columna correcta si difiere de la columna donde se soltó (tarea explícita en
  `tasks.md`).
- **[Riesgo] Orden de ejecución entre el nuevo código de persistencia de posición (handler `onEnd`) y la
  contabilidad de `window.kanbanPaginacion` (handlers `onAdd`/`onRemove` de `carga-progresiva-tablero-kanban`)**
  → Mitigación: verificar manualmente (tarea en `tasks.md`) que ambos mecanismos quedan consistentes tras un
  drag entre columnas con lotes pendientes en origen y/o destino.
- **[Trade-off] El `FOR SELECT ... DO` de reindexado no es set-based puro** → aceptado: el conjunto está
  acotado a las tareas de un desarrollador en una columna, no es ruta sensible a performance (ver Decisión 2).

## Migration Plan

1. Script único en `db-scripts/misTareas/pendientes/<fecha>-orden-kanban-asignacion.sql` con, en este orden:
   `ALTER TABLE ASIGNACION_JK3 ADD ORDEN_KANBAN INTEGER;`, luego `CREATE OR ALTER PROCEDURE` de
   `SET_ORDEN_KANBAN_ASIGNACION` (nuevo), y los `CREATE OR ALTER PROCEDURE` de `SET_TAREA_HORARIOS_DESA`,
   `SET_ASIGNACION_JK3` y `GET_ASIGNACION_DESARROLLADORES` (extensiones). Sin `INSERT`/backfill (Decisión 4).
2. Aplicación condicionada a confirmación explícita del desarrollador (regla dura del repo) -- no se ejecuta
   como parte de este change hasta esa confirmación.
3. Sin plan de rollback especial más allá de revertir el script: `ORDEN_KANBAN` es aditivo (columna nueva
   nullable) y las extensiones de procedures son `CREATE OR ALTER` sobre lógica existente -- un rollback
   restaura el DDL anterior de cada procedure y elimina la columna si hiciera falta.
4. Frontend se despliega junto con el script de BD -- no puede quedar el JS nuevo apuntando a un procedure que
   todavía no existe en la base.
