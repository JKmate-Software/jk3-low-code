# Proposal

## Why

Hoy `cambio_proveedor_no_identificado` genera el movimiento de reclasificación con el tipo de
comprobante (`Movimientos varios`) y el talonario que elige el usuario. El comprobante nuevo tiene que
salir con el mismo tipo de comprobante y talonario que el pago original del proveedor no identificado
(hoy `Anticipo a Proveedores`, talonario 10535), para que la reclasificación quede en la misma serie
que el anticipo que corrige.

## What Changes

- `PROC_INS_RECLASIF_SALDO_PROV` toma, por cada saldo, `COD_TIPO_COMPROBANTE` y `COD_TALONARIO` del
  movimiento original y numera el movimiento nuevo con un número nuevo de ese talonario.
  **BREAKING** (solo para su único consumidor, este formulario): se quitan los parámetros
  `P_COD_TIPO_COMPROBANTE` y `P_COD_TALONARIO`.
- Deja de exigir un tipo `Movimientos varios`. Si el pago original no tiene tipo/talonario válido, no se
  graba nada y se avisa qué pago es.
- El período cerrado se valida con la empresa del tipo de comprobante de cada pago original.
- El formulario quita los selectores `ddlTipCom` (Tipo de comprobante) y `ddlTal` (Talonario), con su
  evento `DDLTIPCOM_ONSELECTITEM` y sus validaciones en el JS.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `cambio_proveedor_no_identificado/reclasificacion-saldo-favor-proveedor`: los datos de la
  reclasificación ya no incluyen tipo ni talonario, y el movimiento nuevo usa los del pago original.

## Impact

- **Formulario**: `JK3-ADA/Forms/170861001-cambio_proveedor_no_identificado/` (tomado en esta
  instancia).
  - Controles a eliminar con `eliminar_control`: `ddlTipCom` (1708686) y `ddlTal` (1708687).
  - Eventos: `eventos/170861001-FORM_ONLOAD.js` y `eventos/170861001-FORM_SCRIPTS.js` (edición del
    `.js` existente). `DDLTIPCOM_ONSELECTITEM` se va con su control.
  - Compilación con `compilar_y_previsualizar`.
- **Webservice** `PROC_INS_RECLASIF_SALDO_PROV`: `eliminar_parametro_webservice` de
  `P_COD_TIPO_COMPROBANTE` y `P_COD_TALONARIO` y `modificar_webservice` del SQL que ejecuta.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_INS_RECLASIF_SALDO_PROV` (cambio de firma; sin cambios de
  esquema). Script `db-scripts/cambio_proveedor_no_identificado/pendientes/apt-reclasif-mismo-talonario-proc-ins.sql`
  y respaldo previo en `rollback/`.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/cambio_proveedor_no_identificado` (riesgo ALTO): llama al webservice
    `PROC_INS_RECLASIF_SALDO_PROV`, que pierde los parámetros `P_COD_TIPO_COMPROBANTE` y
    `P_COD_TALONARIO`. Es el formulario de este change; se ajusta en la misma tanda.
- **Dependencias**: sin dependencias nuevas en `dependencias.json`.
