**Tarea JKmate:** #6819 -- Ordenar comprobantes en reporte Listado Cobranzas a Realizar (Flores)
**Ticket JKmate:** #75385 -- orden de las facturas en listado de cobranzas a realizar

## Why

En el reporte "Listado Cobranzas a Realizar" (cliente Empresa Flores / Parque del Descanso), los
comprobantes de cada cliente salen sin un orden reconocible (ticket #75385, PDF adjunto del
12/11/2026). Así cuesta leer la deuda de un cliente y ubicar un comprobante. El SP que alimenta el
reporte ya ordena, pero el reporte pierde ese orden al agrupar por cliente.

## What Changes

- El reporte web `ReporteCobranzasRealizar` (COD_REPORTE_WEB 1002032) define su propio orden en la
  banda de detalle `Data`: `COD_CLIENTE`, `COBERTURA`, `COD_TALONARIO`, `NRO_COMPROBANTE`, todos
  ascendentes. Es el mismo criterio del SP `PROC_DEUDA_X_CLIENTES`, con el cliente al frente para que
  coincida con el agrupamiento.
- No cambian el SP, el webservice, los totales ni las columnas visibles.

## Capabilities

### New Capabilities
- `listado-cobranzas-a-realizar`: orden de los comprobantes en el reporte "Listado Cobranzas a
  Realizar".

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado:** reporte web `ReporteCobranzasRealizar` (1002032), que existe solo
  en la base del cliente Flores (`flores-test` en `firebird-clientes`). No está en DESARROLLO ni en
  `JK3-ADA/Reportes/`, y no está vinculado a ningún formulario: no hay `form.json`/`form.html` que
  compilar.
- **Tools MCP:** ninguna. El cambio lo hace el desarrollador a mano en el diseñador Stimulsoft de la
  base de Flores: el agente no escribe en bases de cliente, y `modificar_json_reporte` de
  `jk3-DESARROLLO` solo alcanza reportes de DESARROLLO.
- **BD:** sin cambios de esquema y sin scripts en `db-scripts/`. `PROC_DEUDA_X_CLIENTES` y el
  webservice `getDeudaXCliente` (10020692) quedan como están.
- **Dependencias:** ninguna nueva.
- **Consumidores:** `JKMT_DONDE_SE_USA` no existe en la base de Flores. La búsqueda manual en
  `PROCESOS_SISTEMAS_EVENTOS` no encontró eventos que mencionen el reporte (por nombre ni por código)
  y no hay filas en `PROC_SIST_REPORTES_WEB`. Como el cambio es interno al reporte, no afecta a otros
  consumidores del SP ni del webservice.
