**Tarea JKmate:** #6426 -- Importación de movimientos de fondos: nro de comprobante real, impresión, limpieza y validación de tercero/centro de costo
**Ticket JKmate:** #74402 -- Corrección en Interface

# Proposal

## Why

Al importar interfaces en Importación de Movimientos de Fondos (Plenitud), el formulario muestra un
número de comprobante ya usado, no muestra el número realmente grabado ni permite imprimir el soporte,
y queda listo para volver a importar el mismo lote: el usuario, en la duda, reimporta y el movimiento
queda duplicado. Además, filas con cuentas que exigen tercero o centro de costo se importan sin ese
dato (solo se avisa como ALERTA), dejando movimientos sin tercero o sin imputación.

## What Changes

- Al elegir el talonario, el número se obtiene de `PROC_GET_PROX_NRO_COMPROB_REAL2` (misma regla
  `MAX(COMPROBANTES)+1` con la que graba `PROC_UPD_IMPORTA_MOV_FONDO_CC`), en lugar de
  `getNroAEmitirTalonario` (`NUMEROS_EMITIR`, que la importación nunca actualiza).
- Al terminar una importación exitosa se imprime el comprobante del movimiento generado
  (`COD_MOVIMIENTO_FONDO`) con `PROC_GET_FORMATO_COMPROBANTE` + `ReporteJKMT.stimulsoft`.
- Después de guardar, el formulario se limpia por completo (tipo, talonario, número, concepto, grillas,
  totales, `filtro`, `datosValidados`), lo que impide reimportar el mismo lote.
- **Cambio de regla de validación**: en `PROC_VALIDA_IMPORTA_MOV_FONDO`, pasan de ALERTA a ERROR
  (bloquean la importación) la cuenta que asigna tercero sin tercero informado, y la cuenta que asigna
  centro de costo sin centro de costo y/o sin sucursal.
- En DESARROLLO se crean/alinean con Plenitud los objetos de BD del circuito que faltan o difieren.

## Capabilities

### New Capabilities
- `importacion_movimientos_fondos/importacion-movimientos-fondos`: importación de movimientos de
  fondos desde Excel: número de comprobante mostrado, validación de tercero y centro de costo,
  impresión del comprobante generado y limpieza posterior al guardado.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario**: `JK3-ADA/Forms/100841289-importacion_movimientos_fondos/` (abm/importacion_movimientos_fondos).
  Eventos existentes a modificar (edición del `.js`): `TALONARIO_ONSELECTITEM` (100844343),
  `BTNIMPORTAR_CLICK` (100844358), `BTNVALIDAR_CLICK` (100844359), `BTNLIMPIARDATOS_CLICK` (100844345),
  `FORM_SCRIPTS`.
- **Tools MCP**: `linkear_webservice_formulario` (2 webservices), `compilar_y_previsualizar`. Sin
  cambios de controles.
- **BD (DESARROLLO)**, scripts en `db-scripts/importacion_movimientos_fondos/pendientes/`:
  - `ALTER TABLE SEMI_IMPORTA_MOV_FONDO_CC` + `COD_PROVEEDOR`, `COD_CLIENTE`, `COD_EMPLEADO`.
  - `CREATE OR ALTER` `PROC_SET_IMPORTA_MOV_FONDO_CC` (existente, difiere de Plenitud: rollback).
  - `CREATE` `PROC_GET_IMPORTA_MOV_FONDO_CC`, `PROC_UPD_IMPORTA_MOV_FONDO_CC` (no existen en
    DESARROLLO; fuente Plenitud sin cambios).
  - `CREATE` `PROC_VALIDA_IMPORTA_MOV_FONDO` (no existe en DESARROLLO; fuente Plenitud + regla nueva).
- **Dependencias a declarar** en `dependencias.json`: webservices `PROC_GET_PROX_NRO_COMPROB_REAL2`
  (10020614) y `PROC_GET_FORMATO_COMPROBANTE` (111741472). `getNroAEmitirTalonario` deja de usarse.
- **Consumidores de objetos modificados** (`JKMT_DONDE_SE_USA` en Plenitud):
  - `PROC_VALIDA_IMPORTA_MOV_FONDO`: solo `abm/importacion_movimientos_fondos` (webservice) y
    `PROC_UPD_IMPORTA_MOV_FONDO_CC` (interno). Riesgo MEDIO (solo lógica interna, misma firma).
  - `PROC_SET_IMPORTA_MOV_FONDO_CC` en DESARROLLO: pasa de 2 a 7 salidas (agrega totales); solo lo usa
    este formulario. Riesgo BAJO (agrega campos de resultado).
  - `PROC_UPD_IMPORTA_MOV_FONDO_CC`: solo `abm/importacion_movimientos_fondos`. Sin cambios de lógica.
- **Diferencias DESARROLLO vs Plenitud fuera de alcance** (se usan, no se modifican):
  `PROC_ACT_TERCERO_MOV`, `PROC_GET_PROX_NRO_COMPROB_REAL2` (Plenitud tiene caso especial del
  talonario 70; DESARROLLO tiene fallback a `PROC_GET_PROX_NRO_COMP_PRV_REAL`) y
  `PROC_GET_FORMATO_COMPROBANTE`. La regla del número (`MAX+1` sobre `COMPROBANTES`) es la misma en
  ambas bases.
- **Fuera de alcance**: el desfase de `NUMEROS_EMITIR` en los talonarios de integración (179 a 183)
  y la depuración de importaciones duplicadas ya existentes.
