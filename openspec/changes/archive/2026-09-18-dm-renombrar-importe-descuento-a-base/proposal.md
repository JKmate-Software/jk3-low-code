## Why

El change anterior (`dm-guardar-importe-descuento-renovacion`, ya aplicado) agregó
`CONFIG_CUOTA_PER_RENOVA.IMPORTE_DESCUENTO` con la semántica equivocada: guarda el monto del
descuento en sí, cuando en realidad lo que hace falta persistir es el importe bruto (antes del
descuento) — ya que `CONFIG_CUOTA_PER_RENOVA.IMPORTE` guarda el importe neto (con el descuento ya
aplicado). Es una corrección de alcance sobre ese campo, no un requerimiento nuevo de ningún
consumidor.

## What Changes

- **BREAKING** (a nivel de esquema de BD, sin consumidores externos afectados): renombrar la
  columna `CONFIG_CUOTA_PER_RENOVA.IMPORTE_DESCUENTO` → `IMPORTE_BASE` (mismo tipo/nullability,
  `NUMERIC(18,2) DEFAULT 0 NOT NULL`).
- Modificar `PROC_RENOVAR_CONFIG_USU` (procedure ya existente, no se crea uno nuevo): el cálculo del
  descuento (`SUM` de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` con el mismo `CASE` Porcentaje/Fijo, sin
  filtrar por fechas) no cambia. Lo que cambia es que el valor persistido en la columna renombrada
  pasa a ser `:IMPORTE + <descuento_calculado>` (el importe neto más el descuento = el bruto), en
  vez de persistir solo `<descuento_calculado>`.
- Sin backfill de datos históricos: las filas ya grabadas por el change anterior quedan con el
  valor viejo (semánticamente el descuento, no el bruto) bajo el nombre de columna nuevo — decisión
  explícita del desarrollador, no se corrigen con un `UPDATE`.
- `BTNRENOVACION_CLICK.js` no cambia: sigue invocando `PROC_RENOVAR_CONFIG_USU` con los mismos 2
  parámetros (`COD_CONFIGURACION`, `COD_USUARIO`).

**Fuera de alcance (no-goals):**
- No se recalcula `nuevoImporte` vía `JKMT_EVAL_CONFIG` dentro del procedure (mismo no-goal que el
  change anterior).
- No se backfillean filas históricas.
- No se retrofittea el contrato `RESULTADO`/`MENSAJE_ERROR` en `PROC_RENOVAR_CONFIG_USU`.
- No se toca ningún control ni evento JS del formulario.

## Capabilities

### Modified Capabilities
- `generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario`: la renovación manual desde
  `abm/generacion_servicios_sociales` ahora persiste el importe bruto (antes del descuento) en la
  columna `IMPORTE_BASE` (antes `IMPORTE_DESCUENTO`) de `CONFIG_CUOTA_PER_RENOVA`, en vez del monto
  del descuento.

## Impact

- **Código/formulario afectado**: ninguno del lado JK3 low-code (no se toca ningún control ni
  evento de `abm/generacion_servicios_sociales`) — el cambio es enteramente de base de datos.
- **Tools MCP**: ninguna (no hay cambio estructural de formulario).
- **BD**:
  - DDL: `ALTER TABLE CONFIG_CUOTA_PER_RENOVA ALTER IMPORTE_DESCUENTO TO IMPORTE_BASE`.
  - Modificación de `PROC_RENOVAR_CONFIG_USU` (`CREATE OR ALTER PROCEDURE`, objeto ya existente).
  - Ambos van como script en `db-scripts/generacion_servicios_sociales/pendientes/`, con
    confirmación explícita del desarrollador antes de ejecutarse (regla de este repo).
- **Dependencias**: ninguna nueva; `PROC_RENOVAR_CONFIG_USU` ya está declarado en
  `dependencias/dependencias.json` de este formulario.
- **Impacto en consumidores de `PROC_RENOVAR_CONFIG_USU`** (`JKMT_DONDE_SE_USA`): un único
  consumidor real — `abm/generacion_servicios_sociales`, control `btnRenovacion`
  (`BTNRENOVACION_CLICK`), el mismo formulario de este change. Riesgo **BAJO**: no cambia la firma
  de parámetros (`COD_CONFIGURACION`, `COD_USUARIO`), no cambia el flujo JS, es un rename de columna
  más una reinterpretación de un cálculo ya aislado a este único consumidor.
- **Impacto en consumidores de la columna `IMPORTE_DESCUENTO`/`CONFIG_CUOTA_PER_RENOVA`**
  (`get_dependencies`): de todos los procedures/vistas/triggers de la base que tocan esa tabla
  (`CONS_CERTIFICADO_EXT`, `PROC_GENERAR_PRORROGAS`, `PROC_RENOVAR_CONFIG`,
  `PROC_RENOVAR_CONFIG_X_CONT_SS`, `PROC_RENOVAR_CONTSS_CAMBIOFECHA`, `PROC_VALIDAR_RENOVACION`),
  ninguno lee ni escribe el campo `IMPORTE_DESCUENTO` salvo `PROC_RENOVAR_CONFIG_USU`. Ningún
  browser ni reporte declarado en `dependencias/dependencias.json` del formulario la referencia
  tampoco.
