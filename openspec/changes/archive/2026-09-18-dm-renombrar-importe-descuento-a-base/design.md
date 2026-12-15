## Context

Ver `proposal.md` - Why. El estado vivo de `PROC_RENOVAR_CONFIG_USU` y de
`CONFIG_CUOTA_PER_RENOVA` ya incluye lo que agregó `dm-guardar-importe-descuento-renovacion`
(columna `IMPORTE_DESCUENTO`, cálculo de descuento vía `SELECT SUM(...)` sobre
`DESCUENTOS_FIJOS_CUOTAS_PERIOD`) — verificado con `extract_ddl` contra la BD real. Ese change
está aplicado en producción pero todavía no fue archivado (`openspec-archive-change`), así que el
spec principal (`openspec/specs/generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario/spec.md`)
aún no refleja ese comportamiento; el delta de este change lo asume como base real (no como lo
que dice hoy el spec principal desactualizado) y lo corrige.

## Goals / Non-Goals

**Goals:**
- Que `CONFIG_CUOTA_PER_RENOVA` persista, tras cada renovación manual, el importe bruto (antes del
  descuento) bajo un nombre de columna que refleje esa semántica (`IMPORTE_BASE`).
- Reusar exactamente el mismo cálculo de descuento ya existente (mismas tablas, mismo `CASE`
  Porcentaje/Fijo, sin filtrar fechas) — solo cambia qué se hace con el resultado.

**Non-Goals:**
- No se backfillean las filas históricas ya grabadas con la semántica vieja (decisión explícita
  del desarrollador, ver proposal.md).
- No se retrofittea el contrato `RESULTADO`/`MENSAJE_ERROR` en `PROC_RENOVAR_CONFIG_USU` (mismo
  no-goal que el change anterior — sigue sin `RETURNS`, el JS no lo espera).
- No se recalcula `nuevoImporte` vía `JKMT_EVAL_CONFIG` (mismo no-goal que el change anterior).

## Decisions

**Rename vía `ALTER TABLE ... ALTER COLUMN ... TO ...`, no drop+add.**

Firebird 3 soporta renombrar una columna preservando datos, tipo, default y constraints:
```sql
ALTER TABLE CONFIG_CUOTA_PER_RENOVA ALTER COLUMN IMPORTE_DESCUENTO TO IMPORTE_BASE;
```
Preferido sobre `DROP COLUMN` + `ADD COLUMN` porque no requiere backfill de las filas existentes
(que de todos modos no se corrigen, ver Non-Goals) y no toca el `DEFAULT 0 NOT NULL` ya vigente.

**Descubierto al ejecutar contra la instancia real: el rename requiere 3 pasos, no 1.**

Firebird rechaza el `ALTER TABLE ... ALTER COLUMN` mientras `PROC_RENOVAR_CONFIG_USU` siga
referenciando la columna por su nombre viejo (`Column IMPORTE_DESCUENTO from table
CONFIG_CUOTA_PER_RENOVA is referenced in PROC_RENOVAR_CONFIG_USU`). El script queda en 3
statements en vez de 2:
1. `CREATE OR ALTER PROCEDURE` transitorio: mismo cuerpo actual, pero sin `IMPORTE_DESCUENTO` en
   la lista de columnas/valores del `UPDATE OR INSERT INTO CONFIG_CUOTA_PER_RENOVA(...)` — libera
   la dependencia sobre la columna.
2. `ALTER TABLE ... ALTER COLUMN IMPORTE_DESCUENTO TO IMPORTE_BASE` — ya sin nada que la
   referencie.
3. `CREATE OR ALTER PROCEDURE` final: variable y columna ya con el nombre nuevo, con la fórmula
   corregida (`:IMPORTE + <descuento_calculado>`).

Todo dentro del mismo script (mismo archivo en `db-scripts/.../pendientes/`), sin cambiar la
decisión de fondo (rename, no drop+add) ni el resultado final.

**Variable local del procedure: renombrar `IMPORTE_DESCUENTO` a `IMPORTE_BASE` y sumarle `:IMPORTE`
antes del `UPDATE OR INSERT`, sin variable intermedia extra.**

El procedure ya declara `DECLARE VARIABLE IMPORTE_DESCUENTO NUMERIC(18,2)` y hace el `SELECT
SUM(...) INTO :IMPORTE_DESCUENTO` seguido de `IF (:IMPORTE_DESCUENTO IS NULL) THEN
IMPORTE_DESCUENTO = 0`. Se renombra esa variable a `IMPORTE_BASE` (consistente con la columna) y,
inmediatamente después del `IF` que la normaliza a 0, se agrega una línea `IMPORTE_BASE = :IMPORTE
+ :IMPORTE_BASE` — en ese punto la variable ya tiene el total de descuento (0 o el calculado), así
que sumarle `:IMPORTE` la convierte en el importe bruto sin necesitar una variable temporal
separada para el subtotal de descuento.

**Sin backfill de filas históricas.**

Confirmado con el desarrollador (ver proposal.md - Non-Goals). Las filas grabadas antes de este
change quedan con el valor viejo (el monto del descuento) bajo el nombre `IMPORTE_BASE` — una
inconsistencia de datos históricos aceptada explícitamente, no un backfill pendiente de hacer
después.

## Risks / Trade-offs

- **[Riesgo] Filas históricas con semántica vieja bajo el nombre de columna nuevo** → Sin
  mitigación en este change (decisión aceptada); cualquier consulta/reporte futuro sobre
  `IMPORTE_BASE` que abarque datos previos a este change debe tener en cuenta ese corte. No hay
  hoy ningún browser/reporte que lea esa columna (verificado en `dependencias.json` del
  formulario), así que el riesgo es solo sobre consultas ad-hoc futuras.
- **[Riesgo] `ALTER TABLE ... ALTER COLUMN`** → Mitigación: es un rename atómico soportado
  nativamente por Firebird 3, no reconstruye la tabla ni requiere tocar las constraints/FK
  existentes (`PK_CONFIG_CUOTA_PER_RENOVA`, `FK_CONFIG_CUOTA_PER_RENOVA`,
  `FK_CONFIG_CUOTA_PER_RENOVA_USU`).

## Migration Plan

1. Escribir el script (`ALTER TABLE ... ALTER COLUMN ...` + `CREATE OR ALTER PROCEDURE`) en
   `db-scripts/generacion_servicios_sociales/pendientes/`.
2. Mostrárselo al desarrollador y esperar confirmación explícita antes de ejecutarlo (regla del
   repo).
3. Ejecutar (si el agente puede, vía `query_database`) o pedir ejecución manual; mover a
   `aplicados/` con prefijo de fecha recién después de confirmada la aplicación.
4. Sin rollback automatizado: revertir implicaría un `ALTER TABLE ... ALTER COLUMN IMPORTE_BASE TO
   IMPORTE_DESCUENTO` + `CREATE OR ALTER PROCEDURE` con el cuerpo anterior — no se automatiza en
   este change, mismo criterio que el change anterior.
