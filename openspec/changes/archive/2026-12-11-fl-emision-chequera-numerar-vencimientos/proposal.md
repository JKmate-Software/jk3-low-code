**Tarea JKmate:** #7194 -- Emisión de Chequeras: numerar vencimientos al imprimir cupones (VENCIMIENTOS_COMPROBANTES vacía)
**Ticket JKmate:** #75602 -- Configuración de fecha de vencimiento cupones (Zunda)

# Proposal

## Why

Desde `2026-12-02-fl-emision-chequera-vencimientos-datagrid`, la emisión de chequeras deja los vencimientos de cada cupón en `PRE_VENCIMIENTOS_COMPROBANTES`. Pero en Zunda los cupones impresos salen sin vencimientos: `VENCIMIENTOS_COMPROBANTES` no se llena. Al imprimir, `PROC_ASIG_NROCOMP_PREIMPPREJK3` (`abm/ImpresionComprobantes`) le asigna el número a `PRE_COMPROBANTES` y a `PRE_DET_COMPROBANTES`, pero no a `PRE_VENCIMIENTOS_COMPROBANTES`. Después llama a `PREIMP_ACTUALIZAR_COMPROBANTES`, que copia los vencimientos filtrando por `COD_TALONARIO` + `NRO_COMPROBANTE` y no encuentra ninguno. El change anterior verificó solo `PRE_VENCIMIENTOS_COMPROBANTES`, sin imprimir.

## What Changes

- `PROC_ASIG_NROCOMP_PREIMPPREJK3`: al numerar cada precomprobante, actualiza también `NRO_COMPROBANTE` y `COD_TALONARIO` de sus filas en `PRE_VENCIMIENTOS_COMPROBANTES` (por `COD_PREIMPRESION`), antes de llamar a `PREIMP_ACTUALIZAR_COMPROBANTES`. Misma firma.
- El script parte de la versión de Zunda del SP, que además numera `PRE_DET_COMPROBANTES`. DESARROLLO tenía una versión anterior sin ese `UPDATE`: queda igual a Zunda más el `UPDATE` nuevo.
- Fuera de alcance (decisión del desarrollador, 2026-12-11):
  - Numerar las demás `PRE_DET_*` (`_ALICUOTAS`, `_GASTOS`, `_DESCUENTOS`, `_RECARGOS`, `PRE_DET_COMPROBANTES_DET_ALI`). Tampoco pasan a las tablas finales, pero es otro problema.
  - `DESCUENTO`: `PREIMP_ACTUALIZAR_COMPROBANTES` copia solo fecha y `RECARGO`, y ni el reporte del cupón (`PROC_DATOS_REPORTE_CUPONJK3`) ni la cobranza (`BUSCAR_MONTO_COMPROBANTE`) leen `DESCUENTO`. Queda para consultarlo con el cliente.
  - La recuperación de los cupones ya impresos en Zunda: la corre el desarrollador a mano en la base del cliente, fuera de `db-scripts/`.

## Capabilities

### New Capabilities
_(ninguna)_

### Modified Capabilities
- `EmisionChequera/vencimientos-chequera`: se agrega que los vencimientos de cada cupón lleguen a `VENCIMIENTOS_COMPROBANTES` cuando se imprime (se numera) el comprobante.

## Impact

**Formulario afectado:** ninguno cambia. El SP lo usa `abm/ImpresionComprobantes` (1111210211, "Impresion Comprobantes JK3", `FORM_SCRIPTS`, webservice `PROC_ASIG_NROCOMP_PREIMPPREJK3` 111121169). No hace falta tomarlo.

**Tools MCP para el cambio estructural:** ninguna (sin cambios de controles ni eventos).

**Cambios de BD (DESARROLLO, `db-scripts/EmisionChequera/pendientes/`):**
- `01-proc-asig-nrocomp-preimppre-jk3.sql`: `CREATE OR ALTER` de `PROC_ASIG_NROCOMP_PREIMPPREJK3` (rollback en `rollback/`).
- Sin cambios de esquema.

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`):**
- `PROC_ASIG_NROCOMP_PREIMPPREJK3` -> `abm/ImpresionComprobantes` (`FORM_SCRIPTS`, webservice del mismo nombre). **Riesgo MEDIO**: misma firma, cambia la lógica interna. Para los precomprobantes sin vencimientos no hay diferencia: el `UPDATE` no afecta filas. En DESARROLLO cambia además que `PRE_DET_COMPROBANTES` pasa a numerarse y su detalle llega a `DET_COMPROBANTES`, como ya pasa en Zunda.

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna.
