**Ticket JKmate:** #75594 -- Listado de cuenta corrientes de proveedores (fecha del pago)

## Why

En el reporte "Cuenta Corriente de Proveedores por Imputación" (`cuentaCorrienteProveedorPorImputacion`)
las filas de pago (OP) muestran la fecha de la factura que cancelan y no la del pago. Flores (Parque del
Descanso) lo reclamó con las OP P-0001-00002484 y 00002485 del 18/11/2026, que salen con 12/11 y 06/11.
El error está en todos los clientes: en DESARROLLO y Plenitud también. Además, Flores corre una versión
vieja de la cadena del reporte (su Total Saldo por proveedor no cuadra), distinta del estándar que ya
tienen DESARROLLO y Plenitud. Validación y exploración:
`docs/explorations/75594-cta-cte-proveedores-imputacion-fecha-pago-validacion.md` y
`docs/explorations/75594-cta-cte-proveedores-imputacion-exploracion.md`.

## What Changes

- El reporte muestra en la columna Fecha la fecha propia de cada comprobante (`FECHA_COMP_IMPUTADO`):
  en las filas de pago, la del pago. El orden y la agrupación pago-bajo-factura no cambian.
- La columna Retención del reporte muestra `RETENCIONES` (importe con formato que ya calcula el SP del
  VCS). Hoy enlaza `RETENCION`, que la versión del VCS nunca carga y sale vacía.
- `PROC_GET_CTA_CTE_PROV_IMPU_FMT` de DESARROLLO se alinea con el último script del VCS de scripts
  (idéntico a Plenitud): la retención con formato va a `RETENCIONES`, no a `RETENCION` (NUMERIC).
- `CTA_CTE_PROVEEDOR_IMPUTACION`: la retención de las filas de pago se toma del movimiento correcto
  (condición hoy invertida: en pagos a cuenta corriente sale 0) y también se calcula en los pagos
  posteriores al período (`DET_IMPUTACION_FECHA_POST`), que hoy arrastran el valor de la fila anterior.
- `PROC_CTACTEPROVEEDOR_IMPUTACION` borra sus filas de `SEMI_CTA_CTE_PROVEEDOR` al terminar el
  listado (hoy quedan para siempre).
- **Flores**: se lleva la cadena estándar corregida (tabla `SEMI_CTA_CTE_PROVEEDOR` + generador,
  `PROC_GET_RETENCIONES_MOVI`, `DET_CTA_CTE_PROV_IMPUTACION`, `CTA_CTE_PROVEEDOR_IMPUTACION`,
  `PROC_CTACTEPROVEEDOR_IMPUTACION`, `PROC_GET_CTA_CTE_PROV_IMPU_FMT`), con scripts en `otras-bases/`
  que aplica el desarrollador a mano, primero en flores-test. El webservice
  `PROC_GET_CTA_CTE_PROV_IMPU_FMT` y el reporte los publica el desarrollador por su circuito habitual.
  `SALDO_INICIAL_PROVEEDOR` **no** se toca (Flores y Plenitud tienen la misma versión; la distinta es
  la de DESARROLLO).
- Fuera de alcance: Plenitud (queda para otro pase), el saldo inicial que hoy solo se suma al primer
  proveedor del listado, y el formulario `abm/listado_compras_cta_cte_proveedores_imputacion` (igual en
  Flores y DESARROLLO, no cambia).

## Capabilities

### New Capabilities
- `listado_compras_cta_cte_proveedores_imputacion`: contenido del reporte de cuenta corriente de
  proveedores por imputación (fecha por comprobante, retención por fila, totales y limpieza de la
  tabla de trabajo).

### Modified Capabilities
- Ninguna.

## Impact

- **Formulario / reporte**: `abm/listado_compras_cta_cte_proveedores_imputacion` (proceso 1002011680)
  sin cambios; abre `cuentaCorrienteProveedorPorImputacion` (11112141) salvo con `PRJ_FUTURO`
  (`ctaCteProvPorImputacion`, fuera de alcance). El reporte cambia con `obtener_json_reporte` +
  `modificar_json_reporte` (componentes `Text23` Fecha y `Text31` Retención).
- **Tools MCP**: `obtener_json_reporte`, `modificar_json_reporte`, `capturar_vista_previa_reporte`
  (verificación). Sin cambios estructurales de formulario.
- **BD DESARROLLO** (`db-scripts/listado_compras_cta_cte_proveedores_imputacion/pendientes/`):
  `CREATE OR ALTER` de `PROC_GET_CTA_CTE_PROV_IMPU_FMT`, `CTA_CTE_PROVEEDOR_IMPUTACION` y
  `PROC_CTACTEPROVEEDOR_IMPUTACION`, con rollback previo. Sin cambios de esquema.
- **BD Flores** (`.../otras-bases/`, a mano): `CREATE TABLE SEMI_CTA_CTE_PROVEEDOR`,
  `CREATE SEQUENCE GEN_SEMI_CTA_CTE_PROV`, `PROC_GET_RETENCIONES_MOVI` y `PROC_GET_CTA_CTE_PROV_IMPU_FMT`
  nuevos, `DET_CTA_CTE_PROV_IMPUTACION` (suma la salida `COD_MOVIMIENTO_FONDO_CUOTA`),
  `CTA_CTE_PROVEEDOR_IMPUTACION` y `PROC_CTACTEPROVEEDOR_IMPUTACION` (suma `COD_FILTRO` y `TOTAL_*`),
  con rollback de la versión actual.
- **Dependencias**: ninguna nueva en `dependencias.json` (el formulario no está montado; el webservice
  `PROC_GET_CTA_CTE_PROV_IMPU_FMT` ya está linkeado al reporte en DESARROLLO).
- **Consumidores (`JKMT_DONDE_SE_USA` + `RDB$DEPENDENCIES`, DESARROLLO)**:
  - Reporte `cuentaCorrienteProveedorPorImputacion` (riesgo MEDIO): consume el ws
    `PROC_GET_CTA_CTE_PROV_IMPU_FMT`; misma firma, cambia la lógica (fecha y retención). Lo usan todos
    los clientes sin `PRJ_FUTURO`.
  - Reporte `ctaCteProvPorImputacion` (riesgo MEDIO): consume el ws `PROC_CTACTEPROVEEDOR_IMPUTACION`;
    misma firma, cambia la retención de los pagos. Solo con `PRJ_FUTURO`.
  - `PROC_GET_CTA_CTE_PROV_IMPU_FMT` (riesgo MEDIO): consume `PROC_CTACTEPROVEEDOR_IMPUTACION`.
  - `PROC_CTA_CTE_PROVEEDOR_SALDO` y `PROC_CTA_CTE_PROVEEDOR_FECHA` (riesgo BAJO): comparten la tabla
    `SEMI_CTA_CTE_PROVEEDOR`; el borrado nuevo es solo por el `COD_FILTRO` propio (ver design.md).
  - En Flores, `RDB$DEPENDENCIES` solo muestra la propia cadena; `DET_CTA_CTE_PROV_IMPUTACION` (riesgo
    BAJO, suma una salida) solo lo usa `CTA_CTE_PROVEEDOR_IMPUTACION`.
