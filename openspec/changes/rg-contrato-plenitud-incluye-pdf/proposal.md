**Ticket JKmate:** #75202 -- Corrección en contrato PDF clientes

## Why

En Plenitud, el contrato que se imprime desde Generación de Servicios Sociales (botón `btnGenerarPdf`,
reporte `ReportePedidoPlenitud`) no marca la "X" en "Incluye PDF" cuando la solicitud tiene la cobertura
Post Destino Final. `PROC_GET_CONTRATO_VENTASSTMP` solo busca un **servicio adicional** cuyo plan tenga
"PDF" en la **descripción**, pero en las solicitudes el PDF viene como **plan principal** (producto 17,
plan 204 "PRODUCTO PDF PARTICULAR (PLAN POST DESTINO FINAL)"), y los adicionales PDF 150/173 ("POST
DESTINO FINAL...") no tienen "PDF" en el nombre. Reproducido en `plenitud-test` con la solicitud 727779.
Análisis completo: `docs/explorations/75202-contrato-pdf-incluye-pdf-validacion.md`.

## What Changes

- `INCLUYE_PDF` de `PROC_GET_CONTRATO_VENTASSTMP` pasa a ser `'X'` cuando el **plan principal** de la
  solicitud (`CONFIG_CUOTA_PER_CLI_TEMP.COD_PLAN_SERVICIO`) **o** alguno de sus **adicionales**
  (`CONFIG_CLIENTE_SERV_ADIC_TEMP`) es un plan PDF.
- "Plan PDF" se identifica por `PLAN_SERVICIOS_SOCIALES.ABREVIATURA` que contiene `PDF` (hoy: 94, 150,
  173 = `PDF`; 204 = `PLANPDFP`), en lugar del texto de la descripción.
- El cambio se hace sobre la **versión del SP de la base Plenitud** (difiere de la de DESARROLLO). Misma
  firma; solo cambia el valor de `INCLUYE_PDF`.
- Fuera de alcance: `INCLUYE_MESHADA1/2/3`, `VALOR_SEGURO_PDF` (siempre 0) y la versión de DESARROLLO del
  SP (incluido su email fijo de prueba).

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/contrato-incluye-pdf`: marca "Incluye PDF" del contrato de solicitud
  (Plenitud) según los planes PDF de la solicitud, principal o adicional.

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
  - Efecto real: solo cambia `INCLUYE_PDF`, que pasa de vacío a `'X'` en solicitudes con plan PDF. Un
    consumidor que no lea ese campo no ve diferencia.
