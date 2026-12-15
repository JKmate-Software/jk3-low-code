## Context

`PROC_ACT_PLAN_MASIVO_SS(SESION, COD_PLAN_NUEVO)` recorre con un `FOR SELECT` los beneficiarios
seleccionados (`TEMP_VARIABLES_SERV_SOC` con `SESION = :SESION AND SELECCION = 1`) y, para cada uno,
ejecuta `PROC_COPIAR_CUOTAPER_A_TEMPO(:COD_CONFIGURACION)` antes del `UPDATE` que setea
`COD_PLAN_NUEVO` en la tabla `_TEMP` correspondiente. `PROC_COPIAR_CUOTAPER_A_TEMPO` hace `DELETE` +
re-`INSERT` de **todas** las filas `_TEMP` de esa `COD_CONFIGURACION` desde las tablas reales de
origen — no es incremental ni acotado al beneficiario de la vuelta actual. Como los beneficiarios de
una misma solicitud comparten `COD_CONFIGURACION`, cada vuelta del loop borra y recrea el staging de
toda la solicitud, pisando el `COD_PLAN_NUEVO` que la vuelta anterior acababa de setear. Ver
proposal.md - Why.

## Goals / Non-Goals

**Goals:**
- Que `PROC_COPIAR_CUOTAPER_A_TEMPO` se ejecute una única vez por cada `COD_CONFIGURACION` distinto
  presente en la selección, antes de aplicar los `UPDATE` de plan nuevo por beneficiario.
- Mantener sin cambios la firma del procedure (`SESION`, `COD_PLAN_NUEVO` → `RESULTADO`,
  `MENSAJE_ERROR`) y el resto de su contrato (validaciones de "falta seleccionar contratos" y "plan
  inactivo").

**Non-Goals:**
- No se rediseña `PROC_COPIAR_CUOTAPER_A_TEMPO` ni las tablas `_TEMP` que resetea — sigue siendo un
  reset completo por `COD_CONFIGURACION`, solo cambia cuántas veces se invoca por corrida.
- No se toca `PROC_ACT_PRECIOS_TEMP_VAR_MASIV` ni el resto del pipeline de recálculo de cuota — una
  vez que el plan queda bien aplicado a todos los beneficiarios, ese paso ya funciona correctamente
  (filtra por `SESION` y `SELECCION` como corresponde).
- No se modifica el JS de eventos del formulario.

## Decisions

**Deduplicar `COD_CONFIGURACION` en un primer loop, separado del loop de `UPDATE` por beneficiario.**

Se agrega un primer `FOR SELECT DISTINCT COD_CONFIGURACION FROM TEMP_VARIABLES_SERV_SOC WHERE SESION
= :SESION AND SELECCION = 1` que ejecuta `PROC_COPIAR_CUOTAPER_A_TEMPO(:COD_CONFIGURACION)` una sola
vez por cada configuración/solicitud distinta. El loop existente que itera beneficiario por
beneficiario (`COD_CLIENTE`, `ORDEN`, `ORDEN_ORI`) se mantiene igual, pero sin la llamada a
`PROC_COPIAR_CUOTAPER_A_TEMPO` adentro — solo hace los `UPDATE` de `COD_PLAN_NUEVO` sobre las filas
`_TEMP` ya copiadas por el primer loop.

Alternativa considerada: acumular los `COD_CONFIGURACION` ya "copiados" en una estructura en memoria
(array/tabla temporal) dentro del loop original y saltear la llamada si ya se copió. Se descarta por
más compleja sin necesidad — Firebird no tiene arrays nativos fáciles de usar en PSQL para este
chequeo, y un `SELECT DISTINCT` previo expresa la misma idea de forma más simple y ya es
set-based (una fila por configuración distinta), alineado con la convención de preferir
operaciones set-based sobre cursores cuando es posible.

## Risks / Trade-offs

- [Riesgo] Alguna otra vuelta del loop de `UPDATE` podría depender de un efecto colateral de
  `PROC_COPIAR_CUOTAPER_A_TEMPO` que hoy se ejecuta "fresco" en cada vuelta (por ejemplo, si algo más
  además del reset de `_TEMP` dependiera del orden de ejecución) → Mitigación: se leyó el DDL completo
  de `PROC_COPIAR_CUOTAPER_A_TEMPO` (solo hace `DELETE`+`INSERT` de las 5 tablas `_TEMP` por
  `COD_CONFIGURACION`, sin otros efectos) — no hay dependencia oculta del orden más allá del propio
  reset, que es justamente lo que se está corrigiendo.
- [Riesgo] Único consumidor conocido (`btnCambiarPlan` / `CONTROL_FORM_111747170_CLICK`, confirmado
  con `JKMT_DONDE_SE_USA`), pero esa búsqueda es por texto sobre el código guardado y no garantiza
  cobertura total → Mitigación: la firma del procedure no cambia, así que aunque hubiera un
  consumidor no detectado, seguiría pudiendo invocarlo igual sin romper compatibilidad.

## Migration Plan

- El script `CREATE OR ALTER PROCEDURE PROC_ACT_PLAN_MASIVO_SS` se escribe en
  `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/` y se aplica solo tras confirmación
  explícita del desarrollador (regla de seguridad de datos del repo). No requiere migración de datos
  existentes — `TEMP_VARIABLES_SERV_SOC` y las tablas `_TEMP` son staging transitorio por sesión, se
  regeneran en cada corrida.
- Rollback: `CREATE OR ALTER PROCEDURE` con el cuerpo anterior (loop original), mismo mecanismo de
  script en `pendientes/` con confirmación explícita.
