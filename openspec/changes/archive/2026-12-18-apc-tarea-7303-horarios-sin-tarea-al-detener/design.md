# Design

## Context

Ver `proposal.md` (Why). Evidencia verificada el 2026-12-17:

- **`SET_DESCANSO_HORARIOS_DESA`** (`extract_ddl`): cierra el horario recibido. Después busca un
  horario abierto de una tarea con `ES_DESCANSO = 1` (`ESTA_DESCANSO`) y, si no hay ninguno, inserta
  un horario con `COD_ASIGNACION_JK3_PAUSA`, venga o no informado. Devuelve siempre `RESULTADO = 0` y
  `MENSAJE = ''`. `HORARIOS_DESARROLLADORES` no tiene triggers.
- **misTareas, `CONTROL_FORM_17042411_CLICK`** (última versión en la BD, 2026-12-14), función
  `cerrarHorarioYFinalizar`: agrega `COD_ASIGNACION_JK3_PAUSA` solo si `requiereSeleccionDescanso`.
  Eso pasa cuando se detiene la única tarea en curso (`misTareas/forzar-descanso-al-finalizar-unica-tarea`).
  El callback de éxito no lee la respuesta. Con otra tarea en curso no manda la pausa, y de ahí sale
  el registro sin tarea.
- **`abm/control_horarios_desarrolladores`, `btnAceptarFinalizar_CLICK`**: exige motivo antes de
  llamar, así que siempre manda `COD_ASIGNACION_JK3_PAUSA`. Si `MENSAJE` viene con texto, lo muestra
  con `BSAlert`.
- **Datos en DESARROLLO** (clasificados con el mismo criterio de `t7303-prod-01-respaldo.sql`):
  318 sin tarea. `CON_OTRA`: 194 con nota estándar y 1 con otra nota. `SIN_OTRA`: 120 con nota
  estándar y 3 con otra nota.
- `170421183-misTareas` no está montado en esta instancia (`JK3-ADA/Forms/` vacío): hay que tomarlo
  antes de editar el evento.

## Goals / Non-Goals

**Goals:**
- Cerrar en el procedure, no en el formulario, el camino que inserta horarios sin tarea: es la
  garantía que vale para cualquier llamador.
- Dejar el rechazo visible en misTareas.
- Limpiar producción sin perder horas reales, con respaldo y posibilidad de volver atrás.

**Non-Goals:**
- No cambia `SET_TAREA_HORARIOS_DESA`, `SET_DESCANSO_DESARROLLADOR` ni la lógica del selector "Motivo
  de pausa" del tablero.
- No se agrega una restricción `NOT NULL` a `HORARIOS_DESARROLLADORES.COD_ASIGNACION_JK3`. Podría
  romper otros caminos no relevados (p. ej. la edición manual de horas) y no hace falta para cumplir
  la spec. Se puede evaluar en otro change una vez limpia la tabla.
- No se decide acá qué hacer con los `SIN_OTRA` ni con los de nota no estándar: quedan para revisión
  manual (decisión del desarrollador al proponer).
- Fuera de alcance según la tarea: las tools del MCP de tickets (#7214) y los relojes de tareas
  reales abiertos o con duración excesiva.

## Decisions

**D1 -- Insertar la pausa solo si no queda ningún horario abierto con tarea.** El criterio pasa de
"no hay un descanso abierto" a "no hay ningún horario abierto con tarea" (de trabajo o de descanso),
calculado antes del cierre y sin contar el horario que se cierra. Cubre los dos casos sin bifurcar
por llamador: con otra tarea en curso no se inserta nada, y con un descanso abierto tampoco se
duplica (`misTareas/preservar-descanso-activo-finalizar-directo` sigue igual). Los horarios abiertos
sin tarea no cuentan, para que un huérfano viejo no habilite otro.
Alternativa descartada: solo agregar `AND :COD_ASIGNACION_JK3_PAUSA IS NOT NULL` al `INSERT`. Evita el
huérfano, pero con pausa informada y otra tarea en curso (control horarios) seguiría abriendo un
descanso en paralelo a una tarea de trabajo, y no da ningún aviso cuando se rompe la regla de
"siempre hay algo activo".

**D2 -- Sin nada abierto y sin pausa: `RESULTADO = 0` + `MENSAJE`, validado antes de cualquier
`UPDATE`.** Es una validación de negocio del SP que la app llama directamente: según
`convenciones-jkmate:firebird-conventions`, va por contrato y no por excepción. Como corre antes de
los `UPDATE`, no queda nada a medias y no hace falta `WHEN ... DO`. El conteo de D1 se calcula una
sola vez y sirve para las dos cosas.
Alternativa descartada: lanzar una `EX_*` para que el undo automático deshaga el cierre. Agrega una
excepción nueva y en misTareas se vería como error técnico.

**D3 -- Firma sin cambios; `RESULTADO` pasa a 1 en el éxito.** El SP usa `RESULTADO INTEGER` +
`MENSAJE VARCHAR(300)` en lugar del contrato `RESULTADO SMALLINT` + `MENSAJE_ERROR VARCHAR(500)`.
Renombrar la salida es riesgo ALTO: `control_horarios_desarrolladores` lee `resultados[0].MENSAJE`.
Se conservan los nombres y se adopta solo la semántica: 1 es OK y 0 es validación fallida, con
`MENSAJE` vacío en el éxito para que control horarios no muestre un `BSAlert` vacío. Ningún
consumidor lee hoy `RESULTADO`.

**D4 -- misTareas lee `RESULTADO`.** En `cerrarHorarioYFinalizar`, si la respuesta viene vacía o
`RESULTADO != 1`: `$("#modal-detener").hide()`, `BSAlert(MENSAJE || "No se pudo detener la tarea")` y
`recargarTareas()`, así el tablero muestra el estado real (el caso típico es un tablero
desactualizado). Es el mismo patrón del `callbackError` que ya existe. Cumple la regla "nunca tragarse
un error" de `convenciones-jkmate:jk3-javascript-conventions`.

**D5 -- La limpieza va en scripts manuales de producción, en `db-scripts/misTareas/otras-bases/`.**
Es el mismo esquema que `PLENITUD_TERCEROS_DOC_T7277/otras-bases/`. Son DML para producción, que no
pasan por migraciones ni por `pendientes/` → `aplicados/`, que es solo para DESARROLLO.
- `t7303-prod-01-respaldo.sql`: crea `TMP_7303_HORARIOS_SIN_TAREA` con todas las columnas de la tabla,
  más `CLASE`, `NOTA_ESTANDAR` y `ELIMINADO`. Copia todos los registros sin tarea y lista los totales.
- `t7303-prod-02-eliminar-con-otra.sql`: marca y elimina solo `CON_OTRA` con nota estándar.
- `t7303-prod-03-rollback.sql`: reinserta lo marcado, con el mismo código.
- `t7303-prod-04-revision-manual.sql`: lista el resto (solo lectura), con la tarea anterior del
  desarrollador como pista.
Criterio de `CON_OTRA`: otro horario con tarea del mismo desarrollador que empezó antes y seguía
abierto 2 segundos después del inicio. Los 2 segundos descartan el horario recién cerrado por la misma
llamada: según la tarea, el 99 % empieza a menos de 2 s de ese cierre. Nota estándar: vacía, `NULL` o
`'Pausa directa por descanso. Motivo: ...'` (la que deja `SET_DESCANSO_DESARROLLADOR` al cerrar todo
lo abierto). Las demás (en DESARROLLO: `CHECK MANUAL 2`, `VERIFY POST-RESTART`, `Iniciar tarea: 5848`)
van a revisión manual aunque sean `CON_OTRA`.

## Risks / Trade-offs

- [Control horarios con otra tarea en curso ya no abre el descanso elegido] → Es lo que piden los
  criterios de aceptación: la otra tarea queda activa y se cumple la regla. Queda en Impact (riesgo
  MEDIO). El motivo elegido se ignora sin aviso; aceptable, porque no se pierde tiempo registrado.
- [Tablero de misTareas desactualizado: el cliente cree que hay otra en curso y no pide motivo] →
  Ahora ve el `MENSAJE` y el tablero se recarga. Antes quedaba un huérfano en silencio.
- [Limpiar sin haber aplicado el SP en producción sigue generando huérfanos] → El script 01 lo exige
  en el encabezado y la task de producción lo pone como paso previo.
- [La clasificación por 2 s puede mandar a `SIN_OTRA` un caso real `CON_OTRA`, o al revés] → Solo se
  borra automáticamente `CON_OTRA` con nota estándar; además hay respaldo completo y rollback.
- [`DELETE` en producción] → Respaldo completo antes, control de cantidades antes del `COMMIT` y
  rollback por código.

## Migration Plan

1. DESARROLLO: rollback del SP → aplicar `pendientes/set-descanso-horarios-sin-tarea.sql` (con ok) →
   JS de misTareas → compilar → tests.
2. Producción: el SP y el formulario viajan como siempre (migración DDL al archivar + envío del
   formulario). Recién con el SP vigente en producción se corren a mano 01 → revisar listado → 02;
   03 solo si hay que volver atrás; 04 para la revisión manual.
3. Rollback del SP: `rollback/set-descanso-horarios-sin-tarea-rollback.sql` (cuerpo anterior).

## Open Questions

- Qué hacer con cada registro `SIN_OTRA` y con los de nota no estándar: se decide en la revisión
  manual de producción (script 04). No cambia ni el SP ni las tasks de este change.
