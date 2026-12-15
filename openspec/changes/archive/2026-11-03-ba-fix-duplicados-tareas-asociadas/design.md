## Context

`PROC_GET_TAREAS_ASOCIADAS` arma el listado de tareas asociadas a un ticket para
`abm/detalleTicketInterno`. El antecedente análogo ya resuelto,
`misTareas/mensajes-sin-duplicados`, confirma el mismo patrón de causa raíz en este repo: un JOIN
contra `USUARIOS` filtrado solo por `COD_DESARROLLADOR` trae tantas filas como registros de
`USUARIOS` compartan ese código (nombre completo vs. usuario de login), multiplicando el resultado
por asignación. Ver `proposal.md` - Why.

## Goals / Non-Goals

**Goals:**
- Resolver la duplicación en `PROC_GET_TAREAS_ASOCIADAS` sin cambiar las columnas de salida que ya
  consume `detalleTicketInterno`.
- Cambiar el botón "ver" de tarea a `target="_blank"` sin alterar el resto del comportamiento del
  panel de tareas asociadas.

**Non-Goals:**
- No se toca `PROC_GET_MENSAJES_ASIGNACION` ni ningún otro procedure de `abm/misTareas` (ver
  antecedente, fuera de alcance explícito en `proposal.md`).
- No se cambia el criterio de qué tareas se consideran "asociadas" a un ticket, solo que cada una
  aparezca una vez.

## Decisions

- **Deduplicación por `COD_ASIGNACION_JK3`, no `DISTINCT` sobre todas las columnas**: dado que el
  campo que varía entre filas duplicadas es `RESPONSABLE` (no un campo de negocio), un `DISTINCT`
  plano seguiría generando duplicados si el nombre difiere. La corrección debe garantizar una sola
  fila por `COD_ASIGNACION_JK3`, fijando una única fuente para `RESPONSABLE` por asignación (p. ej.
  tomando el primer/último registro de `USUARIOS` por `COD_DESARROLLADOR` con `FIRST 1` en un
  subquery correlacionado, o agregando con `GROUP BY COD_ASIGNACION_JK3` y una función de agregación
  para `RESPONSABLE` si el dialecto de Firebird en uso lo permite) — la implementación concreta queda
  a cargo de quien escriba el script SQL, siguiendo el patrón ya aplicado en
  `PROC_GET_MENSAJES_ASIGNACION` (ver antecedente).
- **Alcance del cambio de BD**: el script de corrección va en
  `db-scripts/detalle_ticket_interno/pendientes/` (regla dura del repo), y antes de darlo por cerrado
  hay que correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN := 'PROC_GET_TAREAS_ASOCIADAS')` para dimensionar
  si algún otro webservice/formulario además de `detalleTicketInterno` consume este procedure (si
  aparece alguno, se documenta el riesgo en `proposal.md` - Impact antes de aplicar).
- **Botón "ver" en pestaña nueva**: cambio acotado al atributo `target` del link/botón "ver" en el
  evento ya existente de la grilla de tareas asociadas — se edita el `.js` del evento directamente
  (no requiere `crear_evento_*`), siguiendo la convención de `jk3-javascript-conventions`.

## Risks / Trade-offs

- [Elegir mal qué registro de `USUARIOS` prevalece al deduplicar podría mostrar un `RESPONSABLE`
  distinto al que el usuario espera] → usar el mismo criterio de selección que ya validó el fix de
  `PROC_GET_MENSAJES_ASIGNACION` (mismo tipo de duplicado, mismo patrón de causa).
- [Otro consumidor no documentado de `PROC_GET_TAREAS_ASOCIADAS` podría depender de recibir una fila
  por combinación `COD_ASIGNACION_JK3` + variante de `RESPONSABLE`] → mitigado corriendo
  `JKMT_DONDE_SE_USA` antes de aplicar el script (ver Decisions).
