## Context

Ver `proposal.md` - Why. Relevante para el diseño:

- `HORARIOS_DESARROLLADORES` (tabla real detrás de `GET_HORARIOS_ASIGNACION`/
  `SET_TAREA_HORARIOS_DESA`) tiene hoy: `COD_HORARIOS_DESARROLLADORES`, `COD_ASIGNACION_JK3`,
  `HORARIO_INICIO`, `HORARIO_FIN`, `NOTA`, `NOTA_FIN`, `COD_DESARROLLADOR`, `ESTADO_ASIGNACION`,
  `PORCENTAJE_INI`, `PORCENTAJE_FIN`, `COD_TIPO_ASIGNACION_JK3`. No tiene ninguna columna de
  trazabilidad de edición manual.
- El flujo de pausa con motivo ya existe y está resuelto por
  `misTareas/forzar-descanso-al-finalizar-unica-tarea` (`modal-detener`, grilla
  `grillaselectasig`, `#txtcodasignacionjk3`, SP `SET_DESCANSO_HORARIOS_DESA` con
  `COD_ASIGNACION_JK3_PAUSA`). Este change no modifica ese flujo, solo le agrega un segundo
  disparador (el timer de inactividad) además del drag-and-drop existente.
- El patrón de timer con `onLoad`/`onUnload` + `clearInterval` ya existe en
  `misTareas/actualizacion-automatica-listado` (polling de 300000 ms) - se reutiliza el mismo
  patrón para el timer de inactividad, con su propio intervalo independiente.
- `GET_HORARIOS_ASIGNACION` tiene 3 consumidores confirmados vía `JKMT_DONDE_SE_USA`:
  `abm/misTareas`, `abm/control_horarios_desarrolladores`, `abm/panel_desarrolladores` - los tres
  solo leen columnas existentes por nombre, agregar columnas nuevas al `RETURNS` no les rompe nada
  (riesgo BAJO, ver proposal.md - Impact).

## Goals / Non-Goals

**Goals:**
- Detectar una tarea `EN_CURSO` sin pausar más allá de un umbral configurable y ofrecer pausarla sin
  perder el flujo de motivo de descanso ya existente.
- Permitir corregir manualmente un registro de horario puntual, con motivo obligatorio y trazabilidad
  visible en el propio historial.

**Non-Goals:**
- No se define en este change el valor exacto del umbral (minutos/horas) - queda a criterio de quien
  implemente, salvo indicación puntual del responsable al tomar la tarea.
- No se toca la lógica de cierre de jornada laboral (`ES_DESCANSO`) en sí, solo se la reutiliza como
  disparador condicional.
- No se permite eliminar ni crear registros de horario manualmente en este change, solo editar uno
  ya existente.

## Decisions

### Umbral del timer de inactividad: valor por defecto + constante central, no por desarrollador
Se usa una única constante de minutos (ej. `UMBRAL_INACTIVIDAD_TAREA_MINUTOS`), definida en
`SCRIPT` del formulario, sin persistirla en base ni hacerla configurable por desarrollador -
consistente con que `actualizacion-automatica-listado` tampoco expone su intervalo (300000 ms) como
configuración. Alternativa descartada: guardar el umbral en `CONFIGURACION_GENERAL` - innecesario
para un valor que no varía por cliente/instalación según lo relevado; si el desarrollador lo
necesita configurable, es una extensión futura, no bloqueante para este change.

### Reutilizar `modal-detener`/`grillaselectasig` sin tocar su lógica interna
El timer de inactividad invoca la misma función de pausa que ya dispara el drag-and-drop fuera de
`EN_CURSO` (mismo chequeo "¿queda otra tarea en curso?" ya implementado para
`forzar-descanso-al-finalizar-unica-tarea`). Alternativa descartada: duplicar el chequeo de "tarea
única en curso" en el nuevo flujo del timer - se descarta porque ya existe y duplicarlo arriesga
divergencia entre ambos caminos de pausa.

### Nuevas columnas en `HORARIOS_DESARROLLADORES`: `ES_EDITADO_MANUAL` / `MOTIVO_EDICION_MANUAL`
Tipos según `firebird-conventions`: `ES_EDITADO_MANUAL SMALLINT` (flag 0/1, default 0) y
`MOTIVO_EDICION_MANUAL BLOB SUB_TYPE TEXT` (texto libre, mismo tipo que `NOTA`/`NOTA_FIN` de la
misma tabla). Se agregan como columnas nuevas (no se reutiliza `NOTA`/`NOTA_FIN` para no mezclar el
motivo de inicio/cierre de tarea con el motivo de una corrección administrativa posterior).

### SP nuevo: `EDITAR_HORARIO_MANUAL`
Nombre elegido por consistencia con el naming ya usado en este mismo formulario para operaciones de
edición puntual (`EDITAR_DESCRIPCION_ASIGNACION`), ya que ninguno de los prefijos documentados en
`firebird-conventions` (`PROC_GET_`/`PROC_LIST_`/`PROC_INS_`/`PROC_DEL_`/`PROC_VAL_`) cubre una
operación de "editar/actualizar". Es un SP público (invocado directo por el webservice vía
`WebserviceJKMT.Ejecutar`), por lo que SHALL devolver el contrato `RESULTADO SMALLINT` /
`MENSAJE_ERROR VARCHAR(500)` definido en `firebird-conventions` (no el `RESULTADO INTEGER`/
`MENSAJE VARCHAR(300)` legado que usa `SET_TAREA_HORARIOS_DESA`, por ser éste un SP nuevo).
Parámetros: `COD_HORARIOS_DESARROLLADORES INTEGER`, `HORARIO_INICIO TIMESTAMP`,
`HORARIO_FIN TIMESTAMP`, `NOTA BLOB SUB_TYPE TEXT`, `MOTIVO_EDICION_MANUAL BLOB SUB_TYPE TEXT`.
SHALL rechazar (`RESULTADO = 0`) si `MOTIVO_EDICION_MANUAL` viene vacío/nulo - la validación de
"obligatorio" no debe depender únicamente del JS cliente. El modal (ver decisión "El valor editado es
el tiempo TOTAL...") no expone un campo de edición de `NOTA` propio -- el JS envía el valor de `NOTA`
ya existente del registro más reciente sin modificarlo, se mantiene el parámetro por si una extensión
futura lo necesita.

### Dos disparadores de UI para el mismo modal, visibles solo si la tarea no está `EN_CURSO`
El modal de edición manual se abre desde (a) un ícono de lápiz que aparece al hacer hover sobre el
bloque de reloj/tiempo de la card en el tablero kanban, y (b) un botón en el panel "Control de
horarios" del detalle de la tarea, equivalente al botón ya existente en el panel "Descripción". Ambos
disparadores SHALL ocultarse/deshabilitarse si la tarea está `EN_CURSO` -- la edición manual es una
corrección posterior, no una herramienta para alterar un timer corriendo (eso ya lo cubre la alerta de
inactividad). Alternativa descartada: permitir editar también en `EN_CURSO` recalculando contra "ahora"
-- se descarta porque complica la semántica (¿qué pasa si el timer sigue corriendo después de guardar?)
sin necesidad real relevada.

Además, SHALL ocultarse/deshabilitarse si la tarea no tiene ningún registro de
`HORARIOS_DESARROLLADORES` -- sin registros no existe el "registro más reciente" que la lógica de
guardado necesita ajustar (ver decisión siguiente), por lo que mostrar el disparador sería engañoso
(no habría nada que editar).

### El valor editado es el tiempo TOTAL de la tarea, no `HORARIO_INICIO`/`HORARIO_FIN` de un registro puntual
A diferencia del planteo original (editar directamente `HORARIO_INICIO`/`HORARIO_FIN` de un registro
elegido de la lista del historial), el modal muestra y edita el tiempo total acumulado de la tarea
(suma de todos sus registros de `HORARIOS_DESARROLLADORES`), con 2 inputs (horas/minutos) prellenados
con ese total. Motivo: el caso de uso real es "se sumaron horas de más por un timer sin pausar y hay
que removerlas del total", no "corregir el horario puntual de un tramo específico".

Al guardar, el sistema SHALL:
1. Calcular la nueva duración total ingresada (horas\*60 + minutos, en minutos).
2. Ubicar el registro de `HORARIOS_DESARROLLADORES` más reciente (mayor `HORARIO_INICIO`) de esa
   tarea -- es el único que se modifica, consistente con el Non-Goal de no crear/eliminar registros.
3. Recalcular `HORARIO_INICIO`/`HORARIO_FIN` de ese registro para que, sumado a la duración de todos
   los demás registros de la tarea (que no se tocan), el total coincida con el valor ingresado --
   ajustando `HORARIO_INICIO` hacia adelante (si se reduce el total) o hacia atrás (si se aumenta),
   manteniendo `HORARIO_FIN` fijo.
4. Invocar `EDITAR_HORARIO_MANUAL` con el `COD_HORARIOS_DESARROLLADORES` de ese registro y sus nuevos
   `HORARIO_INICIO`/`HORARIO_FIN`, igual que en el diseño original del SP (sin cambios en su firma).

Alternativa descartada: prorratear el ajuste entre todos los registros de la tarea -- se descarta por
ambigüedad (no hay forma determinística de "a qué tramo le sacás las horas de más") y porque el caso
real relevado siempre apunta al tramo más reciente.

### El modal renderiza la tarea como card de kanban, con los inputs reemplazando el bloque de tiempo
El modal reutiliza el markup/estilo de la card del kanban (una instancia más grande), reemplazando
únicamente el bloque de tiempo total (reloj) por los 2 inputs numéricos, en la misma posición visual
que ese bloque ocupa en la card real -- el bloque de "horas estimadas" no se toca. Es puramente visual:
los inputs no están ligados a ningún binding de grilla, solo prellenan su valor al abrir el modal y se
leen al guardar.

### Modificar `GET_HORARIOS_ASIGNACION` agregando columnas, sin tocar las existentes
Se agrega `ES_EDITADO_MANUAL` y `MOTIVO_EDICION_MANUAL` al final del `RETURNS` y del `SELECT`/
`INTO`, sin reordenar ni renombrar ninguna columna existente - mantiene el riesgo en BAJO para los
3 consumidores relevados (ver proposal.md - Impact).

## Risks / Trade-offs

- [Riesgo: un umbral fijo en JS puede no ajustarse a todos los flujos de trabajo (ej. tareas que
  legítimamente quedan abiertas de un día para otro)] → Mitigación: el `BSConfirm` es no
  destructivo (responder "Sí" no hace nada), por lo que un umbral demasiado sensible solo genera un
  aviso extra, nunca una pausa forzada sin confirmación.
- [Riesgo: permitir editar `HORARIO_INICIO`/`HORARIO_FIN` manualmente podría usarse para falsear
  horas trabajadas] → Mitigación: motivo obligatorio + marca `ES_EDITADO_MANUAL` visible en el
  propio historial, da trazabilidad completa sin necesidad de bloquear la edición.
- [Riesgo: agregar columnas a `GET_HORARIOS_ASIGNACION` sin confirmar en vivo con los 3 consumidores
  detectados] → Mitigación: ver análisis de riesgo BAJO en proposal.md - Impact (agregar columnas de
  salida no rompe un `SELECT` por nombre de columna); igual queda sujeto a confirmación del
  desarrollador antes de ejecutar el script de BD (ver tasks.md).

## Migration Plan

1. Escribir y confirmar con el desarrollador el script de `ALTER TABLE`/`CREATE OR ALTER PROCEDURE`
   en `db-scripts/misTareas/pendientes/` (ver tasks.md).
2. Tras aplicar el script de BD, dar de alta el webservice del SP nuevo
   (`crear_webservice_desde_procedure`) y linkearlo al formulario.
3. Implementar los controles/eventos del timer, el modal de edición manual y el estilo de
   `visorHistorial()`.
4. Compilar y previsualizar (`compilar_y_previsualizar`) antes de dar el change por terminado.

Rollback: al ser columnas nuevas (no se altera ninguna existente) y un SP nuevo, revertir consiste en
dejar de invocar el SP/columnas nuevas desde el JS - no requiere rollback de datos.
