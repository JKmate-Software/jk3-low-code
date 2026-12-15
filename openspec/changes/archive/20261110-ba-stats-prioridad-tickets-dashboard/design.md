## Context

Ver `proposal.md` - Why/What Changes para la motivación. Contexto técnico relevante que no está
en la propuesta:

- Ya existe en este mismo formulario un procedure hermano, `PROC_GET_PROCESOS_DASHD`, que calcula
  el criterio de "guía publicada" (`AUDIENCIA IN (0,2)` y `ESTADO = 'Publicado'` en
  `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES`) y el período de 30 días
  (`DATEADD(-30 DAY TO CURRENT_DATE)`). El SP nuevo reusa el mismo criterio, no lo reinterpreta.
  Se recomienda revisar su cuerpo con `extract_ddl` antes de escribir el script nuevo, para copiar
  el JOIN exacto a `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES`.
  `JKMT_DONDE_SE_USA` no aplica (ver `proposal.md` - Impact): no estamos modificando ningún SP ni
  webservice existente, todo lo que toca este change es de alta.

## Goals / Non-Goals

**Goals:**
- Que el procedure nuevo sea autocontenido: recibe el período como parámetro de entrada (aunque
  el JS lo llame siempre con 30 días por ahora), para que la tarea futura del selector de rango
  (semana/mes/todos) solo tenga que cambiar el valor que pasa el JS, no el SP.
- Reusar el patrón ya existente en el formulario (procedure `DATASET_PROCEDURE` + `WebserviceJKMT.
  Ejecutar()` + pintado con jQuery) en vez de introducir un mecanismo nuevo.

**Non-Goals:**
- No se implementa el selector de rango de fechas (semana/mes/todos) — queda fijo en 30 días,
  fuera de alcance de este change (ver `proposal.md` - Impact).
- No se toca la grilla `GRID_PRIORIDAD_DOC_PROC` (sigue con datos mock, ver capability
  `dashboardDocumentacionProcesos/grilla-prioridad-tickets`) ni los paneles "Impacto de lo
  documentado"/"Motivo de los tickets" (siguen con datos mock).

## Decisions

**Un solo SP devuelve las 4 cards en una fila (`SELECT FROM PROC_GET_STATS_PRIORIDAD_DASHD`),
en vez de 4 procedures separados.** Las 4 métricas comparten el mismo filtro base (tickets de
`RECLAMOS` en el período con `COD_PROCESO_SISTEMA` no nulo) y la lectura de `ARTICULOS_HELPDESK`/
`ARTICULOS_HELPDESK_VERSIONES` para "guía publicada" se reusa entre la card 3 y la 4. Separarlo en
4 SPs multiplicaría la misma lectura de tablas en 4 roundtrips de `WebserviceJKMT.Ejecutar()` sin
ganar nada, ya que las 4 cards se pintan siempre juntas al mismo tiempo (no hay card que se
oculte/recargue sola).

**Parámetro de entrada `P_DIAS_PERIODO SMALLINT` con valor por defecto, no fecha fija
hardcodeada.** Así la tarea del selector de rango puede pasar otro valor (o, si en el futuro
necesita fechas arbitrarias en vez de "últimos N días", extender el SP agregando parámetros de
fecha sin romper la firma existente, ya que `P_DIAS_PERIODO` seguiría siendo válido como caso por
defecto).

**Contrato de retorno: fila de salida con las métricas, sin el contrato `RESULTADO`/
`MENSAJE_ERROR`.** Siguiendo `firebird-conventions`, ese contrato aplica a SPs que ejecutan una
acción con posibilidad de fallo de negocio (altas/bajas/validaciones); un `PROC_GET_` de solo
lectura devuelve directamente las columnas calculadas, igual que `PROC_GET_PROCESOS_DASHD` ya
existente en este formulario.

**Un solo registro de salida (no un dataset de N filas).** Las 4 stat cards muestran un total
global del período, no una fila por proceso — a diferencia de `GRID_PRIORIDAD_DOC_PROC`, que sí
itera por proceso. El JS indexa `res[0]` como ya hace con otros webservices de una sola fila.

**Alternativa descartada: calcular los porcentajes en el JS en vez de en el SP.** Se descarta
porque el enunciado original pide "los valores coinciden con lo que arrojan las queries
equivalentes ejecutadas a mano" — mantener el cálculo completo (incluyendo porcentajes) dentro
del SP hace que una sola query manual contra la base alcance para verificar cada número, sin tener
que replicar la división en el navegador para comparar.

## Risks / Trade-offs

- [Riesgo] El criterio de "guía publicada" vive duplicado en dos SPs (`PROC_GET_PROCESOS_DASHD` y
  el nuevo) en vez de extraerse a un `PRV_*` compartido → Mitigación: aceptado para este change por
  ser una sola condición (`AUDIENCIA IN (0,2) AND ESTADO = 'Publicado'`) ya estable en el SP
  existente; si cambia, habrá que actualizar ambos SPs a mano. No se crea un `PRV_*` nuevo solo
  para este change para no expandir el alcance de la tarea.
- [Riesgo] Período fijo en 30 días como placeholder puede confundirse con el valor final →
  Mitigación: documentar en el comentario de encabezado del SP y en `tasks.md` que
  `P_DIAS_PERIODO` es el parámetro que la tarea del selector de rango va a variar.
