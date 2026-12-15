## Context

Ver `proposal.md` - Why para la motivación y la revisión post-implementación. Este documento
registra la evidencia real verificada (DDL de los procedures y lectura directa de los `.js` de
eventos involucrados) y el pivote de diagnóstico de la tarea JKmate #6240, en dos etapas:

**Etapa 1 (descartada):** el análisis original de la tarea sugería que `SET_TAREA_HORARIOS_DESA`
necesitaba un cambio de lógica. Leyendo el DDL real de ambos procedures se pensó que **no hacía
falta tocar ningún procedure** -- bastaba con que `FORM_SCRIPTS.js` activara en CASO 3 el mismo
selector "Motivo de pausa" que ya usa CASO 1, reusando `SET_DESCANSO_HORARIOS_DESA` con
`COD_ASIGNACION_JK3_PAUSA`. Se implementó y se probó contra la instancia real.

**Etapa 2 (parcialmente vigente):** probar la Etapa 1 contra la instancia real mostró el problema
real: pedirle al desarrollador elegir de nuevo una tarea de descanso -- aunque fuera la misma que ya
tenía activa -- igual le resetea el timer visible, porque `SET_DESCANSO_HORARIOS_DESA` siempre
inserta una fila *nueva* en `HORARIOS_DESARROLLADORES` con `HORARIO_INICIO = current_timestamp`. El
fix real tiene que evitar que el horario de descanso activo se toque en absoluto en este camino, no
reemplazarlo. Esta etapa asumía que, en la práctica, `modoFinalizarDirecto` siempre encuentra una
tarea de descanso activa -- ver Etapa 3 para el caso en que esa premisa falla.

**Etapa 3 (vigente):** revisión posterior del desarrollador: si por algún bug la invariante "siempre
hay una tarea o descanso activo" ya se violó antes del arrastre (CASO 3 sin ninguna tarea
`ES_DESCANSO` activa en `EN_CURSO`), la Etapa 2 deja silenciosamente al desarrollador sin ninguna
tarea activa -- `SET_TAREA_HORARIOS_DESA` con `IN_PRESERVAR_DESCANSO_ACTIVO: 1` no tiene nada que
preservar, y como el selector está oculto incondicionalmente, nadie elige un reemplazo. Este caso es
anómalo (no es el camino esperado), pero silenciarlo del todo reintroduce el mismo síntoma original
del ticket #6240 en vez de solo correrlo de lugar. El fix: en ese caso puntual (y solo en ese caso),
volver a exigir el selector "Motivo de pausa" como fallback -- ver Decisión 4.

Mecanismo real confirmado (vía `extract_ddl`):
- `SET_TAREA_HORARIOS_DESA`: el bloque `UPDATE ASIGNACION_JK3`/`UPDATE HORARIOS_DESARROLLADORES`
  guardado por `IF (:COD_HORARIOS_DESARROLLADORES > 0) THEN <statement>;` (sin `BEGIN/END`, una sola
  sentencia) solo cubre esas tres actualizaciones puntuales. El bloque que sigue -- `SELECT
  A.ES_DESCANSO ... INTO :TAREA_DESCANSO_ACTIVA` y, si hay una activa, `UPDATE
  HORARIOS_DESARROLLADORES ... HORARIO_FIN = current_timestamp` -- corre **siempre**, sin ningún
  `IF` que lo condicione a `COD_HORARIOS_DESARROLLADORES`. Por eso el caso `modoFinalizarDirecto`
  (que llama con `COD_HORARIOS_DESARROLLADORES = -1`) igual cierra el descanso activo como efecto
  colateral incondicional, antes de insertar el nuevo horario para `COD_ASIGNACION_JK3` (la tarea
  arrastrada).
- `SET_DESCANSO_HORARIOS_DESA`: cierra el horario indicado en `COD_HORARIOS_DESARROLLADORES`, y
  luego revisa si en ESE momento (después del cierre) queda algún `ES_DESCANSO = 1` activo
  (`ESTA_DESCANSO`). Si no queda ninguno, inserta un horario *nuevo* para `COD_ASIGNACION_JK3_PAUSA`
  con `HORARIO_INICIO = current_timestamp` -- esto es lo que resetea el timer visible aunque se
  pase el mismo `COD_ASIGNACION_JK3` que ya estaba activo. Si `COD_ASIGNACION_JK3_PAUSA` no se envía
  y de todos modos no queda ningún descanso activo, ese INSERT igual se ejecuta pero con el
  parámetro en `NULL` -- deja un horario "fantasma" sin tarea asociada (ver Non-Goals, sigue sin
  tocarse: con el fix de abajo, `ESTA_DESCANSO` ya da `1` en este camino y el `INSERT` ni se
  ejecuta).
- `eventos/170421183-FORM_SCRIPTS.js`, línea 1559 (`actualizarTimerDisplays`): el timer que se ve en
  cada card se calcula como `now - tareaData.HORARIO_INICIO` del horario actualmente abierto -- por
  eso una fila nueva (aunque sea para la misma tarea) resetea el timer visualmente, sin importar
  qué `COD_ASIGNACION_JK3_PAUSA` se elija.
- `eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js` (`cerrarHorarioYFinalizar`, línea
  27-50): construye el payload de `SET_DESCANSO_HORARIOS_DESA` agregando `COD_ASIGNACION_JK3_PAUSA`
  únicamente `if (requiereSeleccionDescanso)` -- mecanismo de CASO 1 que la Etapa 1 reusaba para
  CASO 3 y que la Etapa 2 ya no necesita (el selector vuelve a estar siempre oculto en CASO 3).
- `eventos/170421183-17042406-CONTROL_FORM_17042406_CLICK.js` (botón "Iniciar tarea"): también
  invoca `SET_TAREA_HORARIOS_DESA`, con `COD_HORARIOS_DESARROLLADORES` en `-1` cuando no hace falta
  reemplazo explícito (`panelReemplazoVisible` falso) -- es decir, `-1` **no identifica** de forma
  única al caso `modoFinalizarDirecto`: este caller también lo usa para un cambio real de foco del
  desarrollador (empieza a trabajar en una tarea nueva), donde SÍ es correcto cerrar el descanso
  activo como colateral. Por eso la Decisión 1 de abajo no puede bifurcar sobre
  `COD_HORARIOS_DESARROLLADORES` -- hace falta una señal explícita nueva.

## Goals / Non-Goals

**Goals:**
- Que `modoFinalizarDirecto` deje la tarea de descanso activa del desarrollador exactamente como
  estaba -- mismo horario abierto, mismo `HORARIO_INICIO`, mismo timer visible -- sin cerrarla ni
  reemplazarla por una nueva fila.
- Que "Iniciar tarea" (el único otro caller de `SET_TAREA_HORARIOS_DESA`) no cambie de
  comportamiento: ahí sí corresponde cerrar el descanso activo, porque es un cambio real de foco.
- Que si, por algún bug, al momento de disparar `modoFinalizarDirecto` no hay ninguna tarea de
  descanso activa en `EN_CURSO`, el sistema no deje al desarrollador sin ninguna tarea/descanso activo
  en silencio -- en ese caso puntual, exige elegir un motivo de pausa antes de confirmar "Finalizar".

**Non-Goals:**
- No se corrige el caso general (fuera del alcance de este bug) de que `SET_DESCANSO_HORARIOS_DESA`
  pueda insertar un horario con `COD_ASIGNACION_JK3_PAUSA` nulo cuando se lo invoca sin ese
  parámetro y ya no queda ningún descanso activo -- con el fix de este change, en el único camino
  conocido que llegaba a ese estado (`modoFinalizarDirecto`) el descanso activo ya no se cierra, así
  que `ESTA_DESCANSO` sigue dando `1` y el `INSERT` nunca se ejecuta. Si apareciera otro caller con
  el mismo problema, es un change aparte.
- No se reintroduce el selector "Motivo de pausa" en CASO 3 para el camino normal (con descanso
  activo) -- el descanso activo nunca se toca ahí, no hay nada que reemplazar ni elegir. Solo se
  reintroduce, acotado, como fallback del caso anómalo sin ninguna tarea de descanso activa (Decisión
  4) -- no es un regreso general a la Etapa 1.
- No se cambia la lógica de `ORDEN_KANBAN`/reordenamiento dentro de `SET_TAREA_HORARIOS_DESA`, ni el
  resto de `SET_DESCANSO_HORARIOS_DESA` -- el cambio se acota al bloque de cierre colateral del
  descanso.

## Decisions

**Decisión 1 -- Parámetro explícito `IN_PRESERVAR_DESCANSO_ACTIVO` en `SET_TAREA_HORARIOS_DESA`, no
una bifurcación sobre `COD_HORARIOS_DESARROLLADORES`.** Como se documentó en Context, `-1` no
identifica unívocamente a `modoFinalizarDirecto` ("Iniciar tarea" también lo usa). Hace falta que el
caller lo diga explícitamente: `IN_PRESERVAR_DESCANSO_ACTIVO SMALLINT = 0` (default `0`, no rompe
ningún caller existente que no lo pase). En `1`, el procedure omite por completo el bloque `SELECT
... INTO :TAREA_DESCANSO_ACTIVA` + `UPDATE ... HORARIO_FIN` -- el horario de descanso activo, si lo
hay, queda exactamente como estaba. `CONTROL_FORM_17042411_CLICK.js` (rama `modoFinalizarDirecto`)
pasa `1`; `CONTROL_FORM_17042406_CLICK.js` pasa `0` explícito (mismo comportamiento de hoy, sin
depender del default). Alternativa descartada: agregar un parámetro de "tipo de llamada" (enum) en
vez de un flag booleano -- innecesario, solo hay dos casos y un flag ya los distingue sin ambigüedad.

**Decisión 2 -- Revertir el selector de CASO 3 en `FORM_SCRIPTS.js` para el camino normal (con
descanso activo), no dejarlo mostrado incondicionalmente.** La Etapa 1 agregó `hayDescansoActivo`/
mostrar el selector en CASO 3 siempre. Con el fix del procedure, el descanso activo nunca se cierra
en el camino normal, así que no hay ningún reemplazo que elegir ahí -- mostrar el selector en ese
caso sería confuso y innecesario. `requiereSeleccionDescanso` vuelve a depender de
`hayDescansoActivo` (Decisión 4), pero invertido respecto a la Etapa 1: se exige el selector cuando
**no** hay descanso activo (caso anómalo), no cuando sí lo hay.

**Decisión 4 -- Reintroducir `hayDescansoActivo` en CASO 3, pero solo como gate del caso sin ninguna
tarea de descanso activa.** Se recalcula client-side igual que lo hacía la Etapa 1 (recorrer
`window.tareasMap`/las tareas activas del tablero ya cargadas, buscando alguna con `ES_DESCANSO`
verdadero en `EN_CURSO` -- no hace falta ningún query nuevo, el dato ya está en memoria, ver
`FORM_SCRIPTS.js` líneas 514/897 donde ya existe ese mismo patrón de chequeo). En CASO 3:
- Si `hayDescansoActivo` es `true` (caso normal): `requiereSeleccionDescanso = false`, selector
  oculto, igual que hoy -- el descanso activo se preserva intacto vía
  `IN_PRESERVAR_DESCANSO_ACTIVO: 1` (Decisión 1), sin tocarlo.
- Si `hayDescansoActivo` es `false` (caso anómalo, bug): `requiereSeleccionDescanso = true`, se
  muestra el selector "Motivo de pausa" y se obliga a elegir antes de confirmar "Finalizar" --
  reusa el mecanismo ya existente en `CONTROL_FORM_17042411_CLICK.js` (`if (requiereSeleccionDescanso)
  payloadSetDescanso.COD_ASIGNACION_JK3_PAUSA = ...`), que no necesita ningún cambio: ya es genérico,
  solo CASO 3 lo tenía hardcodeado en `false`. `SET_TAREA_HORARIOS_DESA` se sigue llamando con
  `IN_PRESERVAR_DESCANSO_ACTIVO: 1` en ambos sub-casos -- en el anómalo es un no-op (no hay nada que
  preservar), así que no hace falta bifurcar ese payload.
Alternativa descartada: consultar el estado de descanso activo con un webservice nuevo en vez de
reusar `window.tareasMap` -- innecesario, el dato ya está disponible en el cliente y es el mismo que
ya usa el resto del tablero para pintar las cards.

**Decisión 3 -- No tocar `SET_DESCANSO_HORARIOS_DESA`.** Su propio chequeo `ESTA_DESCANSO` ya hace
exactamente lo necesario ("no duplicar" un descanso) una vez que, gracias a la Decisión 1, el
descanso activo llega intacto hasta ese punto. No hace falta ningún cambio ahí.

## Risks / Trade-offs

- [Riesgo] Agregar un parámetro a un stored procedure ya en uso por dos callers reales requiere
  tocar ambos (`CONTROL_FORM_17042411_CLICK.js` y `CONTROL_FORM_17042406_CLICK.js`), no solo uno →
  Mitigación: el default `0` en el procedure cubre cualquier otro caller no identificado hoy (ninguno
  encontrado con `search_objects`/lectura de los `.js` del formulario); de todos modos ambos callers
  conocidos pasan el parámetro explícito para no depender de ese default.
- [Riesgo] Un `ALTER PROCEDURE` requiere el protocolo de `db-scripts/pendientes/` + confirmación
  explícita del desarrollador antes de ejecutarse, a diferencia del enfoque de la Etapa 1 que no
  tocaba la base → Mitigación: es el costo real de corregir el bug correctamente (ver Why); el
  script queda acotado a agregar un único parámetro con default seguro, sin tocar el resto del
  procedure.
