## Context

Ver `proposal.md` - Why. El estado vivo de `PROC_RENOVAR_CONFIG_USU` y de `CONFIG_CUOTA_PER_RENOVA`
ya incluye lo que aplicó `dm-renombrar-importe-descuento-a-base` (columna `IMPORTE_BASE`, fórmula
`:IMPORTE + descuento_calculado`) — verificado con `extract_ddl`/`RDB$PROCEDURES` contra la BD
real. Ese change está aplicado en producción pero todavía no fue archivado, así que el spec
principal (`openspec/specs/generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario/spec.md`)
tampoco refleja esa versión intermedia; el delta de este change asume el estado real de la BD como
base (no lo que dice hoy el spec principal desactualizado) y lo corrige.

## Goals / Non-Goals

**Goals:**
- Que `CONFIG_CUOTA_PER_RENOVA` persista, tras cada renovación manual, el importe neto menos el
  descuento calculado, bajo el nombre de columna `IMPORTE_DESCUENTO`.
- Reusar exactamente el mismo cálculo de descuento ya existente (mismas tablas, mismo `CASE`
  Porcentaje/Fijo, sin filtrar fechas) — solo cambia qué se hace con el resultado.

**Non-Goals:**
- No se backfillean las filas históricas ya grabadas con la semántica "bruto" (confirmado con el
  desarrollador — ver proposal.md).
- No se retrofittea el contrato `RESULTADO`/`MENSAJE_ERROR` en `PROC_RENOVAR_CONFIG_USU`.
- No se recalcula `nuevoImporte` vía `JKMT_EVAL_CONFIG`.

## Decisions

**Rename vía `ALTER TABLE ... ALTER COLUMN ... TO ...` en 3 pasos, mismo patrón que el change
anterior.**

Firebird va a rechazar el `ALTER TABLE ... ALTER COLUMN IMPORTE_BASE TO IMPORTE_DESCUENTO` directo
mientras `PROC_RENOVAR_CONFIG_USU` siga referenciando `IMPORTE_BASE` (mismo error de dependencia
que ya se encontró y documentó en `dm-renombrar-importe-descuento-a-base` - design.md). El script
repite la misma estructura de 3 statements:
1. `CREATE OR ALTER PROCEDURE` transitorio: mismo cuerpo actual, pero sin `IMPORTE_BASE` en la
   lista de columnas/valores del `UPDATE OR INSERT INTO CONFIG_CUOTA_PER_RENOVA(...)` — libera la
   dependencia sobre la columna.
2. `ALTER TABLE ... ALTER COLUMN IMPORTE_BASE TO IMPORTE_DESCUENTO` — ya sin nada que la
   referencie.
3. `CREATE OR ALTER PROCEDURE` final: variable y columna ya con el nombre `IMPORTE_DESCUENTO`, con
   la fórmula corregida (`:IMPORTE - descuento_calculado`).

**Variable local del procedure: renombrar `IMPORTE_BASE` a `IMPORTE_DESCUENTO` y restarla de
`:IMPORTE` (en vez de sumarla), sin variable intermedia extra.**

El procedure ya declara `DECLARE VARIABLE IMPORTE_BASE NUMERIC(18,2)` y hace el `SELECT SUM(...)
INTO :IMPORTE_BASE` seguido de `IF (:IMPORTE_BASE IS NULL) THEN IMPORTE_BASE = 0` y luego
`IMPORTE_BASE = :IMPORTE + :IMPORTE_BASE`. Se renombra la variable a `IMPORTE_DESCUENTO` y esa
última línea cambia el signo: `IMPORTE_DESCUENTO = :IMPORTE - :IMPORTE_DESCUENTO`. En ese punto la
variable ya tenía el total de descuento (0 o el calculado) antes de la resta, igual que en el
change anterior con la suma.

**Sin backfill de filas históricas.**

Confirmado con el desarrollador (ver proposal.md - Non-Goals), pese a ser ya el segundo cambio de
semántica sobre esta columna en pocos días. Las filas grabadas antes de este change quedan con el
valor del importe bruto bajo el nombre `IMPORTE_DESCUENTO` — ninguna fila histórica refleja
correctamente las tres semánticas que tuvo la columna a lo largo de esta cadena de changes.

## Risks / Trade-offs

- **[Riesgo] Historial de datos con tres semánticas distintas bajo el mismo linaje de columna**
  → Sin mitigación en este change (decisión aceptada explícitamente dos veces). Cualquier
  consulta/reporte futuro sobre `IMPORTE_DESCUENTO` que abarque datos de antes de esta cadena de
  changes debe tratarse con cautela. Sigue sin haber hoy ningún browser/reporte que lea esa
  columna.
- **[Riesgo] `ALTER TABLE ... ALTER COLUMN`** → Mismo riesgo/mitigación que el change anterior: es
  un rename atómico soportado nativamente por Firebird 3, no reconstruye la tabla ni toca las
  constraints/FK existentes.

## Migration Plan

1. Escribir el script (3 pasos, ver Decisions) en
   `db-scripts/generacion_servicios_sociales/pendientes/`.
2. Mostrárselo al desarrollador y esperar confirmación explícita antes de ejecutarlo.
3. Ejecutar (vía `query_database` o manualmente por el desarrollador); mover a `aplicados/` con
   prefijo de fecha recién después de confirmada la aplicación.
4. Sin rollback automatizado — mismo criterio que los dos changes anteriores de esta cadena.
