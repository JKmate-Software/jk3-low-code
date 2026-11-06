**Tarea JKmate:** #6671 -- Asignar período de pago de compras: presupuestar las OC con el monto con IVA

# Proposal

## Why

El formulario `asignar_periodo_pago_compras` presupuesta las órdenes de compra por su monto neto, sin IVA: una OC de Gs. 1.200.000 (IVA 10%) queda presupuestada en Gs. 1.090.909,2. El presupuesto por período de pago tiene que reflejar lo que efectivamente se va a pagar al proveedor, que es el total con IVA.

## What Changes

- `PROC_GEN_DET_COM_PROV_PRESUP` calcula el saldo a presupuestar (`SALDO_MONTO`) con IVA incluido, a partir del total de la línea (`DET_COMPROBANTES_PROVEEDORES.TOTAL`) prorrateado por la cantidad pendiente, en lugar del precio unitario neto (`IMPORTE`). Firma sin cambios.
- Como consecuencia, el botón "Asignar períodos" (`PROC_ASIG_PER_PAGO_SEMI_PRESU`) y el campo "Total pendiente" del modal "Periodos del comprobante" pasan a trabajar con el monto con IVA, sin tocarlos.
- `guardarPeriodo()` (`FORM_SCRIPTS`) compara el monto ingresado contra el total pendiente como números; hoy compara los strings de `.val()` y la validación falla según la cantidad de dígitos.
- Fuera de alcance: corregir los períodos ya presupuestados con monto neto en `DET_COMP_PROV_PERIODOS_PAGOS` (se rehacen a mano desde el modal si hace falta).

## Capabilities

### New Capabilities
- `asignar_periodo_pago_compras/presupuesto-periodos-pago`: cálculo del saldo a presupuestar de cada línea de orden de compra y su asignación a períodos de pago (masiva y desde el modal).

### Modified Capabilities

(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1125015036-asignar_periodo_pago_compras/` (`abm/asignar_periodo_pago_compras`). Evento existente `eventos/1125015036-FORM_SCRIPTS.js`, función `guardarPeriodo()`: se edita el `.js` directamente.
- **Tools MCP**: sin cambios estructurales (ni controles ni eventos nuevos). Solo `compilar_y_previsualizar` después de editar `FORM_SCRIPTS`.
- **Base de datos**: sin cambios de esquema. Se modifica la lógica interna de `PROC_GEN_DET_COM_PROV_PRESUP` (`db-scripts/asignar_periodo_pago_compras/pendientes/PROC_GEN_DET_COM_PROV_PRESUP.sql`, respaldo en `rollback/`).
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/asignar_periodo_pago_compras`, `FORM_SCRIPTS` (riesgo MEDIO): llama al webservice `PROC_GEN_DET_COM_PROV_PRESUP`, que cambia solo su lógica interna, misma firma. Es el único consumidor.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
