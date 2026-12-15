## Context

Ver `proposal.md` — Why. El panel "Sus tareas del backlog" (`HTMLBOX_TAREAS_BACKLOG`,
`#170772705`) es el único panel de `abm/dashboardDetallexDesarrollador` que todavía queda con datos
de ejemplo y colores inline, mientras que el resto del formulario (resumen, horas por semana, en qué
se fue el tiempo, tickets donde es responsable) ya migró al patrón real: webservice `*_DASH_X_DES` +
color vía `data-stat-metrica`/`COLORES_METRICA_STATCARD`.

`ESTADO_ASIGNACION` (tabla `ASIGNACION_JK3`, `VARCHAR(35)`) es el campo real de estado de una
asignación. Los valores que hoy existen en datos son `POR INICIAR`, `INICIADA`, `FINALIZA
DESARROLLO`, `FINALIZADA` y `ARCHIVADO` — no hay ninguna fila hoy en `BLOQUEADA` ni `REABIERTA`, pero
el campo no tiene `CHECK`/dominio que limite sus valores posibles, así que ambos son estados válidos
del dominio aunque no tengan uso actual.

## Goals / Non-Goals

**Goals:**
- Reemplazar los 3 valores de ejemplo del panel por conteos reales de `ASIGNACION_JK3` por estado,
  para el desarrollador seleccionado.
- Unificar el mecanismo de color de estas 3 stat-cards con el que ya usan las demás del formulario.

**Non-Goals:**
- No se modifica el panel "Cumplimiento" ni ningún otro panel del formulario.
- No se crea ningún SP/webservice nuevo para "Cumplimiento".
- "límite de 4 en curso" del texto auxiliar sigue siendo un valor de ejemplo (no se pidió hacerlo
  real) — a diferencia de la cantidad de tareas (ver Decisions), que sí se volvió real a pedido del
  desarrollador durante la implementación.

## Decisions

- **Responsable, no actual**: el procedure cuenta por `COD_DESARROLLADOR_RESP` (no
  `COD_DESARROLLADOR_ACTUAL`/`COD_DESARROLLADOR`), siguiendo el mismo criterio ya corregido en
  `misTareas` (ver memoria de proyecto sobre el bug de responsable invertido) — "sus tareas del
  backlog" son las que el desarrollador seleccionado tiene como responsable.
- **Qué cuenta como "backlog"**: los 3 estados que se cuentan y exponen son exactamente
  `POR INICIAR` → "Pendiente por iniciar", `INICIADA` → "Iniciado", y `REABIERTO` → "Reabierta".
  **Corrección confirmada en vivo durante la implementación**: la hipótesis inicial de excluir las
  asignaciones con `NRO_TICKET IS NOT NULL` (interpretando la frase de ejemplo "las de atención no
  se cuentan" como un filtro real) estaba mal — el desarrollador verificó con datos reales
  (`COD_DESARROLLADOR=170421`) que una asignación ligada a un ticket sigue siendo una tarea de
  backlog y debe contar igual. No hay ningún filtro por `NRO_TICKET` ni por
  `TIPO_ASIGNACION_JK3` (esa tabla no tiene ninguna categoría "Atención"); la frase de ejemplo
  nunca fue un filtro funcional real, solo texto de ejemplo del HTML original.
- **Cantidad total de tareas (texto auxiliar)**: a pedido del desarrollador durante la
  implementación, se quita la frase "- las de atención no se cuentan" del texto auxiliar y el "10"
  pasa a ser real: `TOTAL_TAREAS` = todas las asignaciones del desarrollador como responsable que
  NO estén en `FINALIZADA` ni `FINALIZA DESARROLLO` (no se excluye `ARCHIVADO` explícitamente —
  el desarrollador pidió excluir puntualmente esos dos estados, nada más). "límite de 4 en curso"
  sigue siendo de ejemplo (ver Non-Goals).
- **Nombre del procedure**: `PROC_GET_BACKLOG_DASH_X_DES` — prefijo `PROC_GET_` (consulta simple, sin
  alta/baja) + sufijo `_DASH_X_DES` ya establecido en este formulario (`PROC_GET_RESUMEN_DASH_X_DES`,
  `PROC_GET_TIPOS_TAREA_DASH_X_DES`, `PROC_GET_TICK_RESP_DASH_X_DES`). 28 caracteres, dentro del
  límite de 31 de Firebird 3.
- **Contrato de retorno**: sigue el patrón ya usado por `PROC_GET_RESUMEN_DASH_X_DES` — `RESULTADO
  SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` + una columna `INTEGER` por estado
  (`PENDIENTE_POR_INICIAR`, `INICIADO`, `REABIERTA`), devolviendo 0 en vez de `NULL` cuando no hay
  asignaciones en ese estado para el desarrollador (igual que el resto de los `_DASH_X_DES`
  existentes) — el "-" del frontend se aplica solo mientras el webservice todavía no respondió, no
  como traducción de un 0 real.
- **Color por `data-stat-metrica`, no por estado**: aunque las 3 stat-cards representan un
  `ESTADO_ASIGNACION`, se replica el mecanismo ya usado en `HTMLBOX_STAT_CARDS_RESUMEN` y en
  "Tickets donde es responsable" de este mismo formulario (`data-stat-metrica` +
  `COLORES_METRICA_STATCARD`), no `data-stat-estado` + `ESTILOS_ESTADO` — porque los nombres de
  estado del dashboard ("Pendiente por iniciar", "Reabierta") no coinciden 1:1 con los valores reales
  de `ESTADO_ASIGNACION` ni con las claves ya definidas en `ESTILOS_ESTADO` (que cubre estados de
  ticket/reclamo, no de asignación), y mezclar ambos mecanismos para esta stat-card rompería la
  consistencia con el resto del formulario. Se agregan 3 claves nuevas a `COLORES_METRICA_STATCARD`
  en `plantilla.js` (ej. `backlog-pendiente-iniciar`, `backlog-iniciado`, `backlog-reabierta`),
  reusando colores ya en paleta donde el significado coincide (gris para "pendiente", azul para "en
  curso") y uno nuevo para "reabierta" (rojo, consistente con `ESTILOS_ESTADO.REABIERTO` →
  `badge-rojo`).

## Risks / Trade-offs

- [Ningún dato real en `BLOQUEADA`/`REABIERTA` hoy] → el procedure nuevo se prueba con 0 en
  "Reabierta" en la mayoría de los desarrolladores; no bloquea la entrega, pero sí conviene
  verificarlo manualmente con algún desarrollador que tenga asignaciones reabiertas antes de dar la
  tarea por cerrada.
- [`plantilla.js` es compartido por todos los formularios que usan la plantilla "Portal de
  Tickets"] → agregar 3 claves nuevas a `COLORES_METRICA_STATCARD` no cambia el comportamiento de
  ninguna clave existente (son claves nuevas, no se renombra ni reusa ninguna), así que no hay
  riesgo de regresión en otros formularios.
