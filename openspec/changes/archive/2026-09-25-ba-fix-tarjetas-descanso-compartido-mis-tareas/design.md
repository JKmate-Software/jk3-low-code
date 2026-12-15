## Context

Ver `proposal.md` - Why para la motivación. Resumen técnico del estado actual en
`eventos/170421183-FORM_SCRIPTS.js`, función `recargarTareas()`:

- `listaActivas` (de `GET_ACTUAL_HORARIOS_DES`, vía `recargarTareaEnCurso()`) trae una fila por
  cada desarrollador con horario activo -- para un descanso compartido, trae N filas con el mismo
  `COD_ASIGNACION_JK3` pero distinto desarrollador.
- `listaGeneral` (de `GET_ASIGNACION_DESARROLLADORES`) trae la tarea de descanso como un único
  registro (no una fila por desarrollador), porque `ASIGNACION_JK3` es una fila de tarea, no de
  ocupación por desarrollador.
- La fusión actual usa `COD_ASIGNACION_JK3` como clave única en tres puntos (`mapaActivas`, el
  chequeo `existe` antes de `listaGeneral.push(activa)`, y `window.tareasMap`), así que de las N
  filas activas de un mismo descanso compartido solo sobrevive la última.
- `data-id` de cada tarjeta (`construirTarea()`) hoy es `tarea.COD_ASIGNACION_JK3` a secas, y ese
  mismo valor (`idTareaArrastrada`) es la clave que usan ~15 puntos del archivo (drag & drop,
  `calcularPosicionLogicaDestino`, `persistirOrdenKanban`, `moverTareaEnPaginacion`,
  `quitarTareaDePaginacion`, `agregarTareaAPaginacion`, `cambiarEstadoTarea`, `verDetalleTarea`,
  los modales "Iniciar"/"Detener") para leer/escribir en `window.tareasMap`.

## Goals / Non-Goals

**Goals:**
- Que N desarrolladores con fila activa simultánea sobre el mismo `COD_ASIGNACION_JK3` de descanso
  produzcan N entradas independientes en la fusión, cada una con su propia identidad de tarjeta.
- Minimizar el número de puntos del archivo que cambian de comportamiento para el caso no
  compartido (una tarea normal, un solo desarrollador).

**Non-Goals:**
- No se cambia qué procedures se llaman ni sus parámetros (`GET_ASIGNACION_DESARROLLADORES`,
  `GET_ACTUAL_HORARIOS_DES` sin cambios).
- No se resuelve aquí ningún otro bug de `recargarTareas()` no relacionado a la identidad de
  tarjeta compartida (ej. orden, contadores) -- ya cubiertos por specs existentes que este change
  no toca.

## Decisions

### Decisión 1: Clave compuesta uniforme, no condicional
`window.tareasMap` y `data-id` pasan a indexarse SIEMPRE por la clave compuesta
`${COD_ASIGNACION_JK3}::${COD_DESARROLLADOR}` (ej. `"5842::170421"`), incluso para tareas
normales de un solo desarrollador -- no solo para descansos compartidos.

**Por qué:** los ~15 puntos que hoy leen `idTareaArrastrada`/`data-id` como clave de
`window.tareasMap` no distinguen "tarea compartida" de "tarea normal" al momento de leer el
atributo del DOM. Bifurcar el formato de clave según el tipo de tarea obligaría a que cada uno de
esos puntos supiera reconstruir la clave correcta (con o sin desarrollador) antes de consultar el
mapa, multiplicando el riesgo de dejar alguno con el formato viejo. Con una clave uniforme, todos
esos puntos siguen leyendo `data-id`/`idTareaArrastrada` tal cual y usándolo directo como clave del
mapa, sin ninguna rama nueva.

**Alternativa descartada:** clave compuesta solo para tareas con `ES_DESCANSO` y bare
`COD_ASIGNACION_JK3` para el resto. Descartada por el riesgo de cobertura incompleta mencionado
arriba, a cambio de un ahorro cosmético (evitar concatenar un valor ya disponible en tareas
normales).

### Decisión 2: Las llamadas a webservice siguen usando el `COD_ASIGNACION_JK3` real, no la clave compuesta
Todo punto que hoy extrae `COD_ASIGNACION_JK3` de `window.tareasMap[clave].COD_ASIGNACION_JK3`
(ej. para `CAMBIAR_ESTADO_ASIGNACION`, `SET_DESCANSO_HORARIOS_DESA`, etc.) sigue leyendo ese campo
del objeto tarea almacenado, nunca parseando la clave compuesta. La clave compuesta es
exclusivamente un identificador de tarjeta del lado cliente; el valor que via a un procedure sigue
siendo el campo `COD_ASIGNACION_JK3` original de la fila.

### Decisión 3: La deduplicación de descanso pasa de "por `COD_ASIGNACION_JK3`" a "por clave compuesta"
El chequeo `existe` antes de `listaGeneral.push(activa)` (hoy compara solo
`COD_ASIGNACION_JK3`) pasa a comparar la clave compuesta. Así, para un descanso con N
desarrolladores activos, las N filas de `listaActivas` se empujan todas a `listaGeneral` (una vez
que la primera ya cubre el `COD_ASIGNACION_JK3` "base", las siguientes N-1 antes se descartaban por
tener el mismo código; ahora entran porque su clave compuesta -- que incluye el desarrollador -- es
distinta).

## Risks / Trade-offs

- **[Riesgo] Nombre real del campo de desarrollador en la fila que devuelve
  `GET_ACTUAL_HORARIOS_DES` no confirmado en este proposal** (se asume `COD_DESARROLLADOR`, por
  analogía con `HORARIOS_DESARROLLADORES` y con `COD_DESARROLLADOR_ACTUAL` visto en
  `GET_ASIGNACION_DESARROLLADORES`) → Mitigación: primera tarea de implementación (ver
  `tasks.md`) es confirmar el nombre exacto de ese campo contra el procedure real antes de escribir
  la función de clave compuesta.
- **[Riesgo] Alto número de puntos de código a revisar (~15) aumenta la chance de dejar uno con el
  formato de clave viejo, rompiendo silenciosamente click/drag&drop de una tarjeta puntual** →
  Mitigación: centralizar la construcción de la clave compuesta en una única función auxiliar
  (ej. `claveTarea(tarea)`) reutilizada en los tres puntos de `recargarTareas()` y en
  `construirTarea()`, en vez de repetir la concatenación inline en cada lugar; revisar
  exhaustivamente (no solo grep) cada uno de los puntos listados en el Context antes de dar la
  tarea por terminada.
- **[Riesgo] Regresión en capabilities ya existentes que dependen de `window.tareasMap`/`data-id`**
  (`misTareas/bloqueo-mover-descanso-activo`, `misTareas/forzar-descanso-al-finalizar-unica-tarea`,
  `misTareas/orden-persistente-tablero-kanban`) → Mitigación: ninguna de esas capabilities cambia
  de comportamiento observable (siguen operando "sobre la tarjeta arrastrada", que ahora se
  identifica por clave compuesta en vez de bare `COD_ASIGNACION_JK3`), pero se agregan tareas de
  verificación manual explícitas para las tres en `tasks.md` -- no se declaran como Modified
  Capabilities porque su contrato de comportamiento no cambia, solo el mecanismo interno.
