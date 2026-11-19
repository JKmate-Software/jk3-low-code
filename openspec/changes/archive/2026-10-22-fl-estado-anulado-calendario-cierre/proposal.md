**Tarea JKmate:** #6449 -- Mostrar estado ANULADO en grillas de funeraria_calendario_cierre

## Why

En `abm/funeraria_calendario_cierre` las 3 grillas que listan servicios (Servicios, Cremaciones,
Inhumaciones) calculan la columna ESTADO a partir de `FECHA_HORA_FIN_SERV` (CERRADO/PENDIENTE), sin
considerar si el servicio fue anulado (`SERVICIO_SEPELIO.FECHA_ANULACION` con valor). Un servicio
anulado se sigue mostrando como CERRADO o PENDIENTE, lo que confunde al usuario que gestiona el
calendario de cierre.

## What Changes

- Los procedures `PROC_GET_CALE_CIERRE_FUT`, `PROC_GET_CALE_CIERRE_FUT_CRE` y
  `PROC_GET_CALE_CIERRE_FUT_INH` anteponen en su `CASE` de `ESTADO_DESTINO_FINAL` la condición
  `FECHA_ANULACION IS NOT NULL` → `'ANULADO'`, antes de evaluar `CERRADO`/`PENDIENTE`. No cambia la
  firma de los 3 procedures (mismos parámetros, misma lista de columnas de salida).
- Sin cambios de controles, columnas de grilla ni JS: la columna ESTADO de las 3 grillas ya muestra
  el valor de `ESTADO_DESTINO_FINAL` tal cual lo devuelve cada procedure.

## Capabilities

### New Capabilities
- `funeraria_calendario_cierre/estado-anulado-servicios`: estado ANULADO visible en las 3 grillas
  de servicios del calendario de cierre cuando el servicio tiene `FECHA_ANULACION` cargada.

### Modified Capabilities
(ninguna — no hay capability existente que documente el cálculo de ESTADO_DESTINO_FINAL)

## Impact

- **Formulario:** `abm/funeraria_calendario_cierre` (codProceso 1125813940,
  `JK3-ADA/Forms/1125813940-funeraria_calendario_cierre`). Sin cambios de controles/columnas/eventos
  — la columna ESTADO de `gridServicios`, `gridInhumaciones` y `gridCremaciones` ya refleja
  `ESTADO_DESTINO_FINAL` sin lógica propia en JS.
- **Tools MCP:** ninguna (no hay cambio de estructura del formulario).
- **Base de datos:** `CREATE OR ALTER PROCEDURE` sobre los 3 procedures existentes, script en
  `db-scripts/funeraria_calendario_cierre/pendientes/estado-anulado-servicios.sql`, con el estado
  actual de los 3 procedures resguardado antes en
  `db-scripts/funeraria_calendario_cierre/rollback/estado-anulado-servicios-rollback.sql`.
- **Dependencias:** sin dependencias nuevas a declarar — los 3 procedures ya están linkeados al
  formulario vía los webservices homónimos (`PROC_GET_CALE_CIERRE_FUT`/`_CRE`/`_INH`).
- **Impacto en consumidores:** `JKMT_DONDE_SE_USA` sobre los 3 procedures solo encuentra un
  consumidor: el propio `FORM_SCRIPTS` de `abm/funeraria_calendario_cierre` (el mismo formulario que
  este change ya modifica). Riesgo **MEDIO** (cambia solo lógica interna del `CASE`, misma firma) y
  sin impacto fuera de este formulario.
