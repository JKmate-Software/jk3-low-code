## Why

El change anterior (`dm-renombrar-importe-descuento-a-base`, ya aplicado) renombró
`CONFIG_CUOTA_PER_RENOVA.IMPORTE_DESCUENTO` a `IMPORTE_BASE` y la fijó como el importe bruto
(`:IMPORTE` neto + descuento calculado). El desarrollador necesita ahora revertir el nombre a
`IMPORTE_DESCUENTO`, pero con una fórmula nueva — ni la original (change de hace dos días, que
guardaba solo el monto del descuento) ni la del change anterior (el bruto): ahora tiene que
guardar el importe neto **menos** el descuento calculado.

## What Changes

- **BREAKING** (a nivel de esquema de BD, sin consumidores externos afectados): renombrar la
  columna `CONFIG_CUOTA_PER_RENOVA.IMPORTE_BASE` → `IMPORTE_DESCUENTO` (mismo tipo/nullability,
  `NUMERIC(18,2) DEFAULT 0 NOT NULL`). Es un revert de nombre, no un revert de comportamiento.
- Modificar `PROC_RENOVAR_CONFIG_USU` (procedure ya existente): el cálculo del descuento (`SUM` de
  `DESCUENTOS_FIJOS_CUOTAS_PERIOD` con el mismo `CASE` Porcentaje/Fijo, sin filtrar por fechas) no
  cambia. Lo que cambia es el valor final persistido en la columna renombrada: pasa de
  `:IMPORTE + descuento_calculado` (bruto, versión actual) a `:IMPORTE - descuento_calculado`
  (importe neto menos el descuento).
  - Ejemplo: `CONFIG_CUOTAS_PERIODICAS.IMPORTE` = 1000, una fila `TIPO_DESCUENTO='Porcentaje'`,
    `DESCUENTO=10` → descuento calculado = 100 → `IMPORTE_DESCUENTO` = 1000 - 100 = 900.
  - Sin filas de descuento: descuento calculado = 0 → `IMPORTE_DESCUENTO` = 1000 (igual al neto).
- Sin backfill de datos históricos (confirmado con el desarrollador, mismo criterio que los dos
  changes anteriores de esta cadena): las filas ya grabadas con la semántica "bruto" quedan con
  ese valor bajo el nombre `IMPORTE_DESCUENTO` — no reflejan ninguna de las tres semánticas que
  tuvo la columna en su historial completo.
- `BTNRENOVACION_CLICK.js` no cambia: sigue invocando `PROC_RENOVAR_CONFIG_USU` con los mismos 2
  parámetros (`COD_CONFIGURACION`, `COD_USUARIO`).

**Fuera de alcance (no-goals):**
- No se recalcula `nuevoImporte` vía `JKMT_EVAL_CONFIG` (no-goal constante en toda esta cadena de
  changes).
- No se backfillean filas históricas.
- No se retrofittea el contrato `RESULTADO`/`MENSAJE_ERROR` en `PROC_RENOVAR_CONFIG_USU`.
- No se toca ningún control ni evento JS del formulario.

## Capabilities

### Modified Capabilities
- `generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario`: la renovación manual desde
  `abm/generacion_servicios_sociales` ahora persiste, en la columna `IMPORTE_DESCUENTO` (antes
  `IMPORTE_BASE`) de `CONFIG_CUOTA_PER_RENOVA`, el importe neto menos el descuento calculado, en
  vez del importe bruto.

## Impact

- **Código/formulario afectado**: ninguno del lado JK3 low-code — el cambio es enteramente de
  base de datos.
- **Tools MCP**: ninguna (no hay cambio estructural de formulario).
- **BD**:
  - DDL: `ALTER TABLE CONFIG_CUOTA_PER_RENOVA ALTER COLUMN IMPORTE_BASE TO IMPORTE_DESCUENTO`
    (en 3 pasos junto con el procedure, ver `design.md` — Firebird rechaza el rename directo
    mientras el procedure siga referenciando la columna por el nombre viejo, mismo problema ya
    resuelto en el change anterior).
  - Modificación de `PROC_RENOVAR_CONFIG_USU` (`CREATE OR ALTER PROCEDURE`, objeto ya existente).
  - Ambos van como script en `db-scripts/generacion_servicios_sociales/pendientes/`, con
    confirmación explícita del desarrollador antes de ejecutarse.
- **Dependencias**: ninguna nueva; `PROC_RENOVAR_CONFIG_USU` ya está declarado en
  `dependencias/dependencias.json` de este formulario.
- **Impacto en consumidores de `PROC_RENOVAR_CONFIG_USU`** (`JKMT_DONDE_SE_USA`, ya corrido en el
  change anterior, vigente): un único consumidor real — `abm/generacion_servicios_sociales`,
  control `btnRenovacion` (`BTNRENOVACION_CLICK`). Riesgo **BAJO**: no cambia la firma de
  parámetros, no cambia el flujo JS, es un rename de columna más un cambio de fórmula ya aislado a
  este único consumidor.
- **Impacto en consumidores de la columna** (`get_dependencies`, ya corrido, vigente): ningún otro
  procedure/vista/trigger de la base toca ese campo salvo `PROC_RENOVAR_CONFIG_USU`. Ningún
  browser ni reporte del formulario lo referencia.
