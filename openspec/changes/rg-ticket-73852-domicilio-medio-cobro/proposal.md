**Ticket JKmate:** #73852 -- CAMBIO DE DOMICILIO EN LOS ESTADOS DE CUENTA

## Why

Desarrollo Urbano de Tepic necesita que el estado de crédito (que usa el cobrador) indique dónde se le
cobra realmente al cliente cuando el medio de cobro del crédito es a domicilio. El campo "Domicilio
Medio de Cobro" ya existe en `ReporteCuotasCredito` de DESARROLLO (24/08/2026), pero nunca se migró a
Tepic (el ticket se reabrió el 24/11 con "no quedó") y, además, el dato sale mal: `PROC_GET_DET_CRE_X_COD`
toma el último medio de cobro del cliente en lugar del medio del crédito. Análisis completo en
`docs/explorations/73852-domicilio-estado-cuenta-validacion.md`.

## What Changes

- `PROC_GET_DET_CRE_X_COD`: el campo de salida `DIRECCION_MEDIO_COBRO` pasa a calcularse con
  `LUGAR_COBRO_SEGUN_MEDIO(CR.COD_MEDIO_COBRO)`: devuelve `DETALLE` solo si `TIPO = 'DOMICILIO'` y `NULL`
  en cualquier otro tipo (banco, tarjeta, convenio). Reemplaza el `FIRST 1 … FROM
  LUGAR_COBROS_CLIENTES(CR.COD_CLIENTE) ORDER BY COD_MEDIO_COBRO DESC` (último medio del cliente).
  Misma firma (parámetros y columnas de salida sin cambios).
- `ReporteCuotasCredito` (COD_REPORTE_WEB 1008414): **sin cambios** en DESARROLLO. Conserva "Domicilio"
  (particular, `datosPersonalClientes.DIRECCION`) y "Domicilio Medio de Cobro" (Text62/Text105,
  `getDetalleCreditoXCod.DIRECCION_MEDIO_COBRO`).
- Migración a Tepic del SP y de la versión vigente del reporte de DESARROLLO (diff contra Tepic v7:
  solo el cambio de este ticket).

## Capabilities

### New Capabilities
- `consultageneralcliente/estado-credito-domicilio-cobro`: qué domicilio de cobro muestra el estado de
  crédito según el medio de cobro del crédito.

### Modified Capabilities
_(ninguna)_

## Impact

- **Código / formulario afectado**: ningún formulario cambia. El reporte `ReporteCuotasCredito` se abre
  desde `abm/consultageneralcliente`, `abm/lista_creditos`, `abm/autorizar_contrato_credito`,
  `abm/confirmacion_precontratos` y `abm/infoparcelas` (`JKMT_DONDE_SE_USA`, DESARROLLO).
- **Tools MCP**: ninguna de estructura (sin controles, eventos ni cambios de reporte). Solo lectura/
  verificación con `firebird-desarrollo` y `firebird-clientes` (`tepic-remote-test`).
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GET_DET_CRE_X_COD` (misma firma) →
  `db-scripts/consultageneralcliente/pendientes/rg-73852-proc-get-det-cre-x-cod.sql`, con respaldo previo
  en `rollback/`. Sin cambios de esquema.
- **Consumidores de `PROC_GET_DET_CRE_X_COD`** (vía webservice `getDetalleCreditoXCod`; cambio de lógica
  interna, misma firma → riesgo **MEDIO** según tabla, verificado como bajo en la práctica):
  - `ReporteCuotasCredito` (riesgo MEDIO): único reporte que muestra `DIRECCION_MEDIO_COBRO`; es el
    objetivo del cambio.
  - `ReporteCuotasCreditoDescuento`, `ReporteCuotasCreditoIvanMartinez`, `reporteEstadoMantenimiento_RepDom`
    (riesgo MEDIO nominal): consumen el webservice pero no muestran `DIRECCION_MEDIO_COBRO` en su versión
    vigente; no cambia lo que imprimen.
- **Dependencias nuevas**: ninguna.
- **Clientes**: la migración a Tepic es parte del alcance; otros clientes reciben la corrección del SP
  cuando se les migre (mejora: hoy podrían ver el domicilio de otro crédito).
