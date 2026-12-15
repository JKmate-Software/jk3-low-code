**Ticket JKmate:** #75202 -- Corrección en contrato PDF clientes

> Incluye además el pedido de Diego Quintana (Plenitud, 2026-11-11) sobre el titular del encabezado del
> mismo contrato; el ticket anterior que lo originó no tiene número ubicado.

## Why

En Plenitud, el contrato que se imprime desde Generación de Servicios Sociales (botón `btnGenerarPdf`,
reporte `ReportePedidoPlenitud`) no marca la "X" en "Incluye PDF" cuando la solicitud tiene la cobertura
Post Destino Final. `PROC_GET_CONTRATO_VENTASSTMP` solo busca un **servicio adicional** cuyo plan tenga
"PDF" en la **descripción**, pero en las solicitudes el PDF viene como **plan principal** (producto 17,
plan 204 "PRODUCTO PDF PARTICULAR (PLAN POST DESTINO FINAL)"), y los adicionales PDF 150/173 ("POST
DESTINO FINAL...") no tienen "PDF" en el nombre. Reproducido en `plenitud-test` con la solicitud 727779.
Análisis completo: `docs/explorations/75202-contrato-pdf-incluye-pdf-validacion.md`.

Además, cuando un contrato tuvo **cambio de titular**, el encabezado del mismo contrato muestra al titular
retirado en vez del vigente (la grilla de protegidos ya sale bien: `PROC_GET_CLIENTES_CONTRATO` filtra
`FECHA_SALIDA IS NULL`). Caso: contrato 394434 en `plenitud-or-test`. `CONFIG_CUOTA_PER_CLI_TEMP` (y la
definitiva) tienen dos filas con parentesco Titular: FLOR EUGENIA VILLEGAS RAMIREZ con salida 2026-10-27 y
JESSICA ANDREA RODAS VILLEGAS vigente. El bucle principal del SP filtra solo por parentesco, devuelve dos
filas (Flor primero) y el reporte toma la primera. Además `BARRIO` de la segunda fila arrastra el de la
primera (Jessica no tiene barrio cargado).

## What Changes

- `INCLUYE_PDF` de `PROC_GET_CONTRATO_VENTASSTMP` pasa a ser `'X'` cuando el **plan principal** de la
  solicitud (`CONFIG_CUOTA_PER_CLI_TEMP.COD_PLAN_SERVICIO`) **o** alguno de sus **adicionales** es un plan
  PDF, ya sea adicional de la solicitud (`CONFIG_CUO_PER_SERV_ADIC_TEMP`, donde está el caso del ticket:
  475506 con el 173 "POST DESTINO FINAL") o de un integrante (`CONFIG_CLIENTE_SERV_ADIC_TEMP`).
- "Plan PDF" se identifica por `PLAN_SERVICIOS_SOCIALES.ABREVIATURA` que contiene `PDF` (hoy: 94, 150,
  173 = `PDF`; 204 = `PLANPDFP`), en lugar del texto de la descripción.
- El bucle principal de `PROC_GET_CONTRATO_VENTASSTMP` devuelve **un único titular, priorizando el
  vigente**: `FIRST 1 ... ORDER BY IIF(CP.FECHA_SALIDA IS NULL, 0, 1), CP.FECHA_SALIDA DESC`. Si no hay
  titular vigente (contrato dado de baja), toma el de salida más reciente. Colateral: `BARRIO` deja de
  arrastrar el valor del titular anterior (queda vacío si el titular vigente no tiene barrio).
- El cambio se hace sobre la **versión del SP de la base Plenitud** (difiere de la de DESARROLLO). Misma
  firma; cambian `INCLUYE_PDF` y la elección del titular (como máximo una fila por configuración).
- Fuera de alcance: `INCLUYE_MESHADA1/2/3`, `VALOR_SEGURO_PDF` (siempre 0), la versión de DESARROLLO del
  SP (incluido su email fijo de prueba) y `PROC_GET_CONTRATO_VENTASS` (mismo criterio de titular sin
  `FECHA_SALIDA`, pero no alimenta este encabezado).

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/contrato-incluye-pdf`: marca "Incluye PDF" del contrato de solicitud
  (Plenitud) según los planes PDF de la solicitud, principal o adicional.
- `generacion_servicios_sociales/contrato-titular-vigente`: el encabezado del contrato (Plenitud) muestra
  un único titular, el vigente, tras un cambio de titular.

### Modified Capabilities
- Ninguna.

## Impact

- **Código / formulario**: ningún cambio en formularios. Formulario de origen del reclamo:
  `JK3-ADA/Forms/111161007-generacion_servicios_sociales` (no montado en esta instancia; no se toca).
  Reporte `ReportePedidoPlenitud` (`.mrt` del servidor): sin cambios.
- **Tools MCP**: no aplica (sin cambios estructurales).
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GET_CONTRATO_VENTASSTMP` (versión Plenitud), script en
  `db-scripts/generacion_servicios_sociales/pendientes/proc-get-contrato-ventasstmp-incluye-pdf-plenitud.sql`,
  con respaldo previo en `rollback/`. Sin cambios de esquema. **Destino: base Plenitud**, lo aplica el
  desarrollador a mano (los scripts de `db-scripts/` no se aplican por el agente en bases de clientes).
- **Dependencias nuevas** (`dependencias.json`): ninguna.
- **Consumidores de `PROC_GET_CONTRATO_VENTASSTMP`** (`JKMT_DONDE_SE_USA` en `plenitud-test`; riesgo
  **MEDIO**: cambia solo lógica interna, misma firma). Todos vía webservice
  `ws_crm_mostrar_datos_contrato_tmp`:
  - Formularios: `abm/AutorizarVentaTemporal`, `abm/crm_firmas`, `abm/crm_paso5`,
    `abm/modificarcontratos`, `abm/sf_firmas`, `abm/sf_paso5`, `abm/visualizacion_datos_contratos_ss2`,
    `abm/vss_paso4` (riesgo MEDIO).
  - Reportes: `ReportePedidoPlenitud` (objetivo del cambio), `ReporteContratoJardinesTemp` (riesgo MEDIO).
  - Efecto real: `INCLUYE_PDF` pasa de vacío a `'X'` en solicitudes con plan PDF (un consumidor que no lea
    ese campo no ve diferencia), y en contratos con cambio de titular el SP devuelve una fila (la del
    titular vigente) en vez de dos. Riesgo sigue MEDIO: es un SP de cabecera de contrato; ningún consumidor
    debería depender de recibir varias filas.
