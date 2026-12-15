**Tarea JKmate:** #6357 -- Pendiente de cobro historico en funeraria_calendario_cierre (no solo mes actual)

## Why

La caja "Pendiente de cobro" de `abm/funeraria_calendario_cierre` hoy surge de restar
`TOTAL_FACTURADO_MES - TOTAL_COBRADO_MES`, ambos acotados al mes de la fecha vigente del
calendario. Eso esconde deuda de meses anteriores: un servicio de sepelio facturado en un mes
pasado y todavía impago deja de aparecer en la caja apenas cambia el mes, aunque la deuda siga
existiendo. El indicador debe reflejar el pendiente de cobro acumulado real, no solo el del
período corriente.

## What Changes

- El procedure `PROC_GET_RECAUDACION_SERV_SEP` deja de calcular `TOTAL_PENDIENTE_COBRO` como
  `TOTAL_FACTURADO_MES - TOTAL_COBRADO_MES` y pasa a calcularlo con una consulta propia sobre
  todos los comprobantes de servicios de sepelio facturados y no anulados (sin acotar por fecha):
  para comprobantes no financiados, el saldo pendiente surge de `PENDIENTE = 1`; para comprobantes
  financiados (`COD_CREDITO` no nulo), surge de `TOTAL` menos las `CUOTAS` no anuladas ya pagadas.
- `TOTAL_FACTURADO_MES`, `TOTAL_COBRADO_MES` y `TOTAL_COBRADO_DIA` no cambian: siguen acotados al
  mes/día de `P_FECHA_REFERENCIA` como hoy.
- Sin cambios en el JS del evento (`eventos/1125813940-FORM_SCRIPTS.js`) ni en los controles
  `HTMLBOX`: siguen pintando el mismo campo de salida `TOTAL_PENDIENTE_COBRO`, que ahora trae un
  valor histórico en vez de mensual.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `funeraria_calendario_cierre/recaudacion-servicios-sepelio`: el requirement "Cálculo de
  recaudación distingue facturado de cobrado" cambia para que `TOTAL_PENDIENTE_COBRO` sea un
  acumulado histórico de comprobantes con saldo pendiente, no `facturado del mes - cobrado del mes`.

## Impact

- **Código/formulario afectado**: `abm/funeraria_calendario_cierre` (`COD_PROCESO_SISTEMA`
  1125813940) — sin cambios de JS/controles, solo cambia el valor que ya reciben.
- **Tools MCP**: ninguna (no hay cambio estructural de formulario, solo de SP).
- **Cambios de BD**: sí — `CREATE OR ALTER PROCEDURE PROC_GET_RECAUDACION_SERV_SEP`, modificando el
  cálculo de `TOTAL_PENDIENTE_COBRO`. Script a redactar en
  `db-scripts/funeraria_calendario_cierre/pendientes/` (ver tasks.md), nunca ejecutado directo.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — el webservice que expone
  `PROC_GET_RECAUDACION_SERV_SEP` ya está linkeado al formulario desde su creación original.
- **Consumidores de `PROC_GET_RECAUDACION_SERV_SEP`** (`JKMT_DONDE_SE_USA`): un único consumidor,
  `abm/funeraria_calendario_cierre` (función `FORM_SCRIPTS`) — el mismo formulario de este change,
  riesgo MEDIO (misma firma de entrada/salida, cambia solo la lógica interna de
  `TOTAL_PENDIENTE_COBRO`).
