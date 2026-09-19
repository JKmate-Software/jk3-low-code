**Tarea JKmate:** #6034 -- Reporte web de recibo de Movimientos de Fondos (formato fiscal Honduras) tomando como base el formulario Delphi

## Why

El recibo fiscal de un movimiento de fondos (instancia HONDURAS) hoy solo se emite desde el
sistema Delphi legado. Para poder discontinuar esa dependencia y emitir el comprobante desde JK3,
hace falta un reporte web que replique exactamente el formato fiscal vigente (numeración,
rótulos, importe en letras) -- es un comprobante con valor fiscal, no admite rediseño.

## What Changes

- **Extender el procedure ya existente `CONS_RECIBO_MOVIMIENTO_ENCAB(COD_MOVIMIENTO_FONDO)`**
  (cabecera del recibo de movimiento de fondos, ya usado por 4 reportes JK3 reales:
  `reporteReciboCaja`, `reporteReciboCajaTicket_BellVille`, `reporteReciboCaja_SepeliosCielo`,
  `reporteReciboDeCobroTepic`) agregando las columnas de salida que le faltan para el formato
  fiscal Honduras -- forma de pago Efectivo/Cheque/T-C + banco/tarjeta + número, "Recibo
  provisional No.", número de comprobante con formato Honduras, e importe en letras envuelto en
  `"LPS " + ... + " ***************"` -- replicando el mismo patrón `IF (PRJ_HONDURAS)` que ya usa
  `PROC_REP_FACTURACION_ENCAB` (el equivalente para facturas que el desarrollador ya implementó).
  Ninguna columna existente se renombra, quita ni cambia de tipo.
- **Extender `CUOTAS_IMPUTADAS_MOV(COD_MOVIMIENTO_FONDO)`** (variante de `CUOTAS_IMPUTADAS` --la
  función que usa el Delphi original-- ya parametrizada igual que `CONS_RECIBO_MOVIMIENTO_ENCAB`)
  agregando un fallback a `MOVIMIENTOS_FONDOS.CONCEPTO` para movimientos sin cuotas/créditos
  asociados, para las líneas de detalle/concepto del recibo. Se descartaron antes
  `RECIBO_CUOTAS_IMPUTADAS` (parámetros distintos) y `LIST_DET_MOVIMIENTOS_FONDOS` (el que sugiere
  la tarea original, pero su descripción sale de `CUENTAS_FONDOS` -- cuenta contable genérica, no
  el texto de detalle esperado).
- **No se crea ningún stored procedure nuevo** -- se descartó esa alternativa: toda la lógica de
  cabecera (empresa/sucursal, cliente, importe en letras) ya la resuelve `CONS_RECIBO_MOVIMIENTO_ENCAB`
  y el patrón multi-tenant del proyecto es extender el procedure existente por precompilador, no
  bifurcar en uno paralelo (ver `firebird-conventions`).
- **El reporte web JK3 (Stimulsoft) lo arma el desarrollador manualmente** en la instancia
  HONDURAS -- fuera del alcance de este change crear el reporte, sus webservices o vincularlo a un
  formulario. Este change entrega únicamente el contrato de datos (los dos procedures) que ese
  reporte va a consumir.

## Capabilities

### New Capabilities
- `movimientos_fondos/recibo-fiscal-honduras`: contrato de datos (procedures existentes,
  extendidos donde hace falta) que alimenta el recibo fiscal Honduras de un movimiento de fondos,
  con el mismo contenido/formato que el comprobante Delphi de referencia. El reporte web en sí lo
  arma el desarrollador manualmente, fuera de este change.

### Modified Capabilities
(No hay una capability de OpenSpec previa que cubra `CONS_RECIBO_MOVIMIENTO_ENCAB` -- es código
preexistente sin spec propio. Se documenta igual como modificación real de código en `Impact`
abajo, aunque OpenSpec no tenga un `spec.md` anterior del cual partir un delta `MODIFIED`.)

## Impact

- **Objeto de BD extendido:** `CONS_RECIBO_MOVIMIENTO_ENCAB` (procedure). Se agregan columnas de
  salida nuevas (forma de pago, recibo provisional, importe en letras envuelto, y
  propuesta/parcela/manzana/localidad -- copiado de `PROC_REP_FACTURACION_ENCAB`) bajo una rama
  `IF (PRJ_HONDURAS)`, sin tocar las columnas existentes. **Consumidores actuales que hay que no romper** (confirmado con
  `JKMT_DONDE_SE_USA('CONS_RECIBO_MOVIMIENTO_ENCAB', NULL, NULL, NULL)`): reportes
  `reporteReciboCaja`, `reporteReciboCajaTicket_BellVille`, `reporteReciboCaja_SepeliosCielo`,
  `reporteReciboDeCobroTepic`, todos vía el webservice `CONS_RECIBO_MOVIMIENTO_ENCAB`
  (`COD_METODO_WEBSERVICE 111741613`). Clasificación de riesgo: **BAJO** (agregar columna de
  salida nueva, según la tabla de impacto de `jkmate-propose`) -- ninguno de esos 4 reportes usa
  las columnas nuevas, así que las ignoran sin cambio de comportamiento.
- **Objeto de BD extendido:** `CUOTAS_IMPUTADAS_MOV` (procedure). Sin consumidores previos
  (`JKMT_DONDE_SE_USA` no devuelve nada) -- se le agregó un fallback a `MOVIMIENTOS_FONDOS.CONCEPTO`
  para movimientos sin cuotas/créditos asociados, sin riesgo de romper nada existente. El
  desarrollador ya registró su webservice (`COD_METODO_WEBSERVICE 111741922`).
  **Punto abierto:** el texto exacto del renglón simple del mockup Delphi
  (`"0-0001-00074401 - Pago <cliente>"`) no se reprodujo -- se usa `MOVIMIENTOS_FONDOS.CONCEPTO`
  como aproximación, pendiente de confirmar con el desarrollador si alcanza (ver `design.md`).
- **No se crea ningún procedure nuevo** (se descartó `PROC_GET_RECIBO_MOV_FONDO`/
  `PROC_LIST_DET_RECIBO_MOV_FONDO`/`UTIL_NUM_A_LETRAS` de una iteración anterior de este change).
- **Encabezado de empresa:** resuelto -- `CONS_RECIBO_MOVIMIENTO_ENCAB` ya lo trae desde
  `EMPRESAS`/`SUCURSALES` (config real, no hardcodeado), cumpliendo el criterio de aceptación
  original de la tarea D-6034 sin trabajo adicional.
- **Fuera de alcance de este change:** crear el reporte web, sus webservices, o vincularlo a un
  formulario/proceso JK3 -- lo hace el desarrollador manualmente en la instancia HONDURAS.
- **Tools MCP relevantes:** ninguna de estructura de formulario/reporte (no aplican). Solo
  `query_database` para verificar los procedures contra datos reales antes de que el desarrollador
  arme el reporte.
- **Cambios de BD:** scripts `ALTER PROCEDURE CONS_RECIBO_MOVIMIENTO_ENCAB` y
  `ALTER PROCEDURE CUOTAS_IMPUTADAS_MOV`, cada uno en `db-scripts/<NombreProcedure>/pendientes/`
  (carpeta nombrada por el procedure, mismo criterio ya usado en el repo para
  `db-scripts/PROC_ANAL_CERT_PLENITUD/` cuando el cambio no pertenece a un formulario puntual). Se
  ejecutan solo con confirmación explícita del desarrollador (ambos ya aplicados y verificados, ver
  `tasks.md`).
- **Dependencias:** ninguna dependencia nueva que declarar en `dependencias/dependencias.json` --
  no se toca ningún formulario en este change.
