## Context

`EDITAR_HORARIO_MANUAL` es un SP público (invocado directamente por el webservice homónimo desde
`abm/misTareas`, sin SP intermedio) que hoy hace `UPDATE` sobre el registro de
`HORARIOS_DESARROLLADORES` indicado por `COD_HORARIOS_DESARROLLADORES`. Ver proposal.md - Why para la
motivación del cambio y el spec `misTareas/edicion-manual-horas-tarea` para el contrato de
comportamiento esperado.

## Goals / Non-Goals

**Goals:**
- Que `EDITAR_HORARIO_MANUAL` inserte un registro nuevo en `HORARIOS_DESARROLLADORES` en vez de
  modificar el existente, sin cambiar su firma de entrada/salida (mismos parámetros, mismo contrato
  `RESULTADO`/`MENSAJE_ERROR`).
- Preservar el historial completo: cada edición manual queda como un registro propio, encadenado a la
  misma tarea.
- Poder bajar el total de horas de la tarea a cualquier valor ingresado, incluso por debajo de la
  suma de los registros previos ya preservados (no solo del registro más reciente) -- el caso de uso
  real ("me olvidé de pausar") es justamente reducir un total inflado por error.

**Non-Goals:**
- No se rediseña el panel "Control de horarios" (`visorHistorial()`) ni su renderizado (HTML/CSS) --
  ya soporta cualquier cantidad de registros con `ES_EDITADO_MANUAL = 1`, incluyendo el patrón
  "antes -> después" vía `DURACION_ANTERIOR_MIN` (ver `misTareas/visor-historial-horarios-card`, sin
  cambios). Sí cambia el ORDEN de las filas que `visorHistorial()` recibe de
  `GET_HORARIOS_ASIGNACION` para renderizar (ver Decisions) -- el renderizado en sí, fila por fila,
  no se toca.
- No se agrega UI para visualizar/diferenciar un "árbol" de ediciones encadenadas más allá de lo que
  ya muestra el historial (fuera de alcance según proposal.md).
- No se renombra el SP a la convención `PROC_*`/`PRV_*` de `firebird-conventions` -- es una
  modificación de un objeto existente, no una creación; renombrarlo rompería el webservice
  `EDITAR_HORARIO_MANUAL` ya linkeado sin ningún beneficio funcional.

## Decisions

- **UPDATE -> INSERT manteniendo la firma**: `COD_HORARIOS_DESARROLLADORES` se sigue recibiendo y
  usando para `SELECT` los valores del registro más reciente (de ahí sale `COD_ASIGNACION_JK3`,
  `COD_DESARROLLADOR`, `COD_TIPO_ASIGNACION_JK3` y la duración anterior), pero ya no se usa como
  `WHERE` de un `UPDATE`. En su lugar, esos valores se copian a un `INSERT` nuevo junto con
  `HORARIO_INICIO`/`HORARIO_FIN` recalculados, `NOTA`, `MOTIVO_EDICION_MANUAL`, `ES_EDITADO_MANUAL = 1`
  y `DURACION_ANTERIOR_MIN`. Alternativa descartada: agregar un parámetro nuevo
  `P_COD_ASIGNACION_JK3` para no depender del registro previo -- se descarta porque mantiene la
  firma actual intacta (menor impacto en el único consumidor) y porque el dato ya es derivable del
  registro más reciente sin pedírselo de nuevo al cliente.
- **`COD_HORARIOS_DESARROLLADORES` deja de ser mutado, pasa a ser solo de lectura dentro del SP**: el
  nombre del parámetro no cambia (evita romper el webservice), pero su semántica interna pasa de "fila
  a actualizar" a "fila de referencia para copiar/derivar valores". Se documenta en el comentario de
  encabezado del SP para que quede claro a futuro.
- **Nueva PK vía el generador ya existente de la tabla**: el `INSERT` usa el mismo generador/sequence
  que ya usa el flujo normal de fichado para `COD_HORARIOS_DESARROLLADORES` (no se crea uno nuevo).
- **Sin `WHEN ... DO`**: se mantiene el patrón actual del SP (sin captura de excepciones), conforme a
  `firebird-conventions` -- ante cualquier error en el `INSERT`, Firebird deshace automáticamente el
  cambio.
- **El modal de edición siempre re-consulta el estado real antes de armar la edición, no reusa
  caché**: `abrirModalEditarHorasManual` (en `170421183-FORM_SCRIPTS.js`) tenía un atajo -- si el
  detalle de la misma tarea ya estaba abierto y `historialHorariosActual` (poblado por la última
  corrida de `visorHistorial()`) tenía datos, reusaba ese arreglo cacheado en vez de volver a llamar
  a `GET_HORARIOS_ASIGNACION`. Con el `UPDATE` anterior esto era inofensivo: el "registro más
  reciente" de la tarea nunca cambiaba de identidad entre una edición y otra (siempre el mismo
  `COD_HORARIOS_DESARROLLADORES`). Con el `INSERT` nuevo, cada edición manual crea un registro con
  un `COD_HORARIOS_DESARROLLADORES` distinto -- y `historialHorariosActual` solo se refresca en dos
  puntos: al abrir el detalle de la tarea (`verDetalleTarea`) y después de guardar una edición
  manual (`btn_guardar_horas_manual_CLICK.js`). Ninguna otra acción que inserte un registro nuevo en
  `HORARIOS_DESARROLLADORES` para la tarea con el detalle ya abierto (pausar, reanudar, finalizar,
  vía `SET_TAREA_HORARIOS_DESA`) refresca ese caché -- no es una condición de carrera de timing, es
  una desactualización garantizada del caché frente a esas acciones. El resultado: el modal de
  edición puede anclarse sobre un registro stale, dando `DURACION_ANTERIOR_MIN`/`HORARIO_FIN`/
  `totalOtrosRegistrosMin` incorrectos. Confirmado con datos reales (tarea `COD_ASIGNACION_JK3 =
  6127`): una segunda edición manual seguida quedó con `DURACION_ANTERIOR_MIN = 0` en vez de `60`,
  por anclarse sobre el registro de fichada automática original en vez del insertado por la primera
  edición. Fix: `abrirModalEditarHorasManual`
  elimina la rama de reuso de caché y siempre llama a `GET_HORARIOS_ASIGNACION` antes de poblar
  `tareaEditandoHorasManual`, garantizando que el "registro más reciente" usado como base sea
  siempre el real de la base al momento de abrir el modal (no uno potencialmente obsoleto). Costo
  aceptado: una consulta de red extra al reabrir el modal para la misma tarea, en vez de reusar el
  caché -- no es un hot path.
- **`GET_HORARIOS_ASIGNACION` ordena por `COD_HORARIOS_DESARROLLADORES DESC`, no por
  `HORARIO_INICIO DESC`**: incluso con el fix anterior (modal siempre fresco), el problema persiste
  porque la propia noción de "registro más reciente" (`registrosHorario[0]`, tanto para el panel
  como para el modal) depende del `ORDER BY` de este SP. Una edición manual recalcula
  `HORARIO_INICIO` HACIA ATRÁS (para que la suma total dé el valor ingresado), así que un registro
  recién insertado por una edición puede tener un `HORARIO_INICIO` más viejo que otros registros
  reales posteriores de la misma tarea (ej. un fichaje de pausar/reanudar hecho después) -- ordenar
  por `HORARIO_INICIO` dejó de ser un proxy válido de "orden de creación/acción" en cuanto hay
  backdating de por medio. Confirmado con datos reales (tarea `COD_ASIGNACION_JK3 = 6127`): dos
  ediciones manuales consecutivas quedaron con valores IDÉNTICOS (`HORARIO_INICIO`/`HORARIO_FIN`/
  `DURACION_ANTERIOR_MIN = 0` ambas), porque las dos tomaron como "más reciente"
  (`registrosHorario[0]`, ordenado por `HORARIO_INICIO DESC`) el mismo registro de fichaje
  automático -- cuya `HORARIO_INICIO` real (recién ocurrida) seguía siendo más tardía que la
  `HORARIO_INICIO` backdateada de la primera edición. `COD_HORARIOS_DESARROLLADORES` es secuencial
  (`GEN_ID`) y sí refleja siempre el orden real de creación, sin importar qué `HORARIO_INICIO`
  calculado tenga cada registro -- es el criterio correcto tanto para el orden visual del panel como
  para la selección del registro-base de la próxima edición. Sin cambios de parámetros ni columnas
  de `RETURNS`, solo el `ORDER BY`.
- **El registro nuevo puede tener duración negativa (es una resta al total, no una ventana de trabajo
  real)**: el total que se ve en cualquier lado (kanban, "Horas sobre estimado", panel) es siempre
  `SUM(DATEDIFF(minute, HORARIO_INICIO, HORARIO_FIN))` sobre TODOS los registros de la tarea
  (confirmado en `GET_ASIGNACION_DESARROLLADORES`, sin cambios de este change). Como los registros
  previos quedan intactos por diseño, la única forma aritmética de que esa suma dé exactamente el
  total que el desarrollador ingresa -- incluso por debajo de lo ya acumulado -- es permitir que
  `nuevaDuracionRegistroMin` (JS, `btn_guardar_horas_manual_CLICK.js`) dé negativo en vez de
  bloquearlo. Se elimina el `if (nuevaDuracionRegistroMin < 0) { warning; return; }` existente -- ya
  no hace falta, porque un resultado negativo es un caso válido (una corrección que resta), no un
  error. El único caso que sigue sin sentido y se mantiene sin tocar es `totalNuevoMin` en sí mismo
  negativo, que la UI ya no permite (input numérico sin signo).
- **Formato de `HORAS_TRABAJADAS`/duración corregido para negativos**: la fórmula existente
  (`DATEDIFF(...) / 60 || ':' || lpad(DATEDIFF(...) - (.../60*60), 2, '0')`, ya usada antes de este
  change) produce texto roto con minutos negativos (ej. `-2:-10` en vez de `-2:10`), porque la
  división entera trunca hacia cero y el resto queda negativo. Se corrige tomando el signo aparte y
  formateando el valor absoluto -- **sin usar `ABS()`**: en esta instancia de Firebird, `ABS()`
  promueve el entero a `DOUBLE PRECISION` (UDF externo clásico), así que la división deja de ser
  entera y el `||` concatena el decimal completo (`0.016666...`), rompiendo el `VARCHAR(10)` con
  "numeric overflow, string right truncation" incluso para duraciones chicas. Se usa en cambio
  `CASE WHEN dif < 0 THEN -dif ELSE dif END` (negación directa, sin función), que preserva el tipo
  entero. Aplicado en dos lugares: `GET_HORARIOS_ASIGNACION` (columna
  `HORAS_TRABAJADAS`, badge de cada card) y la función `duracionAnteriorFormateada` del lado del
  cliente (`visorHistorial()`, para el "antes -> después" cuando el registro anterior también era una
  resta). **No** se toca la fórmula de `GET_ASIGNACION_DESARROLLADORES` (el total agregado del
  kanban/"Horas sobre estimado") -- ese total es la SUMA final, que en el uso real siempre queda
  >= 0 (el desarrollador nunca ingresa un total negativo), así que no necesita el mismo arreglo; ver
  Risks.
- **La base del cálculo del total es TODO lo que ya existe, sin excluir el registro más reciente**:
  `continuarAbrirModalEditarHorasManual` armaba `totalOtrosRegistrosMin` restando la duración del
  registro más reciente del total actual -- correcto bajo el `UPDATE` viejo (ese registro iba a ser
  reemplazado, así que no debía contarse dos veces), pero **incorrecto** bajo el `INSERT` nuevo: el
  registro más reciente no se reemplaza, sigue existiendo y sumando para siempre en
  `HORARIOS_DESARROLLADORES`. Excluirlo de la base hace que cada edición sucesiva "pierda" esa
  duración, acumulando error en cada edición encadenada (confirmado con datos reales, tarea
  `COD_ASIGNACION_JK3 = 6256`: varias ediciones seguidas de "10hs" terminaron en un total real de
  "6hs"). Renombrado a `totalExistenteMin` (suma de TODOS los registros, sin excepción) en
  `170421183-FORM_SCRIPTS.js` y `170421183-170772734-btn_guardar_horas_manual_CLICK.js`. De paso se
  corrigió `aMin()` (la función que parsea un string `"H:MM"` de vuelta a minutos): no aplicaba el
  signo negativo a la parte de minutos, dando una magnitud incorrecta para valores negativos
  (`"-2:10"` parseaba como `-110` en vez de `-130`).
- **Script vía `db-scripts/`, no ejecución directa**: conforme a la regla de seguridad de datos del
  repo, cada `CREATE OR ALTER PROCEDURE` (`EDITAR_HORARIO_MANUAL`, `GET_HORARIOS_ASIGNACION` x2 --
  orden y formato) se escribe en su propio archivo bajo `db-scripts/misTareas/pendientes/` y espera
  confirmación explícita del desarrollador antes de aplicarse.

## Risks / Trade-offs

- [Cada edición manual repetida sobre la misma tarea acumula un registro más en
  `HORARIOS_DESARROLLADORES`, en vez de uno solo] -> Mitigación: es el comportamiento buscado
  explícitamente por la tarea 7037 (preservar historial); el panel ya está preparado para renderizar
  N cards por tarea.
- [Instancias con datos ya "pisados" por el bug anterior no recuperan el historial perdido
  retroactivamente] -> Mitigación: fuera de alcance -- este change corrige el comportamiento hacia
  adelante, no repara historial ya perdido (no hay forma de reconstruirlo sin backup).
- [El cálculo de `HORARIO_INICIO`/`HORARIO_FIN` del nuevo registro para que la suma total coincida
  con el valor ingresado reutiliza la misma fórmula que ya usaba el `UPDATE` actual] -> Mitigación:
  no se modifica esa fórmula, solo el destino (`INSERT` vs `UPDATE`), acotando el riesgo de
  introducir un cálculo nuevo incorrecto.
- [Eliminar el atajo de caché agrega una consulta de red extra cada vez que se reabre el modal para
  la misma tarea] -> Mitigación: es una acción manual del usuario (abrir el modal), no un bucle ni
  un hot path -- el costo es despreciable frente a la corrección del dato base de la edición.
- [Cambiar el `ORDER BY` de `GET_HORARIOS_ASIGNACION` afecta a los 3 consumidores conocidos del SP
  (`abm/misTareas`, `abm/control_horarios_desarrolladores`, `abm/panel_desarrolladores`), no solo a
  `abm/misTareas`] -> Mitigación: riesgo bajo -- en ausencia de ediciones manuales backdated, el
  orden por `COD_HORARIOS_DESARROLLADORES` coincide con el orden por `HORARIO_INICIO` (ambos crecen
  monótonamente con el tiempo real), así que ningún consumidor nota diferencia salvo en el caso que
  este change corrige.
- [Permitir registros con duración negativa deja la puerta abierta a que, en un escenario artificial
  (muchas restas encadenadas sin ningún registro positivo de por medio), la SUMA total de
  `GET_ASIGNACION_DESARROLLADORES` termine siendo negativa, cuyo formato no se corrige en este
  change] -> Mitigación: no es un caso real -- el total ingresado por el desarrollador en el modal
  nunca es negativo (input numérico sin signo), así que la suma agregada de la tarea no puede quedar
  negativa salvo manipulación directa de la base fuera del flujo normal (fuera de alcance).
- [Los 3 consumidores de `GET_HORARIOS_ASIGNACION` (ver riesgo del `ORDER BY`) también reciben ahora
  `HORAS_TRABAJADAS` con el formato de negativos corregido] -> Mitigación: mismo riesgo bajo -- antes
  de este change ningún registro individual daba negativo (no existía la resta), así que el formato
  viejo nunca se ejercitaba en la práctica; el cambio solo agrega un caso que antes directamente no
  podía ocurrir, no modifica el formato de los positivos existentes.

## Migration Plan

1. Escribir el `CREATE OR ALTER PROCEDURE EDITAR_HORARIO_MANUAL` corregido en
   `db-scripts/misTareas/pendientes/corregir-editar-horario-manual-insert.sql`.
2. Mostrárselo al desarrollador y esperar confirmación explícita antes de ejecutarlo contra la base
   (ver tasks.md).
3. Ajustar `abrirModalEditarHorasManual` (JS) para que siempre re-consulte `GET_HORARIOS_ASIGNACION`
   en vez de reusar `historialHorariosActual` cacheado, y compilar el formulario.
4. Escribir el `CREATE OR ALTER PROCEDURE GET_HORARIOS_ASIGNACION` corregido (`ORDER BY` por
   `COD_HORARIOS_DESARROLLADORES DESC`) en su propio script de `db-scripts/misTareas/pendientes/`,
   mostrarlo al desarrollador y esperar confirmación explícita antes de ejecutarlo.
5. Tras aplicar ambos scripts, validar manualmente los escenarios del spec (edición simple, doble
   edición sobre la misma tarea, edición de una fichada automática preexistente, edición tras
   pausar/reanudar sin reabrir el detalle) contra la instancia de desarrollo.
6. Sacar el bloqueo de `nuevaDuracionRegistroMin < 0` en `btn_guardar_horas_manual_CLICK.js`, y
   escribir un tercer `CREATE OR ALTER PROCEDURE GET_HORARIOS_ASIGNACION` (formato de
   `HORAS_TRABAJADAS` para negativos) en su propio script de `db-scripts/misTareas/pendientes/`,
   mostrarlo al desarrollador y esperar confirmación antes de ejecutarlo; corregir también
   `duracionAnteriorFormateada` (JS) para negativos y compilar.
7. Validar manualmente que bajar el total de una tarea con historial previo (incluso por debajo de
   lo ya acumulado) inserta la resta correspondiente y el total que queda coincide con lo ingresado
   en todos los lugares que lo muestran (kanban, "Horas sobre estimado", panel).
8. No requiere rollback de datos (no se borra nada); un rollback de código es simplemente volver a
   aplicar la versión anterior de cada `CREATE OR ALTER PROCEDURE` (y de cada `.js`) si hiciera
   falta.
