# Tasks

## 1. Traer a DESARROLLO la versión de producción

- [ ] 1.1 Extraer la versión actual de `PROC_LISTADO_BONIFICA_CONTABLES` en DESARROLLO (`extract_ddl` de
      `jk3-TEPIC`, envuelto en `SET TERM`) a
      `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/rollback/apt-bonificaciones-01-sync-prod-rollback.sql`;
      verificar que tenga 23 salidas y el bloque `CUOTAS_PERIODICAS`.
- [ ] 1.2 Verificar que tepic-prod no cambió desde la propuesta: `SELECT CHAR_LENGTH(RDB$PROCEDURE_SOURCE)
      FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LISTADO_BONIFICA_CONTABLES'` con
      `firebird-clientes` (`base: tepic-prod`) devuelve 8190. Si no, regenerar
      `pendientes/apt-bonificaciones-01-sync-prod.sql` desde la fuente nueva antes de seguir.
- [ ] 1.3 Aplicar `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/pendientes/apt-bonificaciones-01-sync-prod.sql`
      en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Verificar: `RDB$VALID_BLR = 1`, 2 entradas y
      27 salidas con los mismos nombres y tipos que en tepic-prod (`RDB$PROCEDURE_PARAMETERS` en ambas bases),
      y que `SELECT COUNT(*) FROM PROC_LISTADO_BONIFICA_CONTABLES('<desde>', '<hasta>')` sobre un mes con
      NC en DESARROLLO devuelve filas en los dos bloques (incluye el literal `'Nota de crédito'`).

## 2. Agregar la salida SUBGRUPO

- [ ] 2.1 Respaldar el estado posterior a 1.3 en
      `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/rollback/apt-bonificaciones-02-subgrupo-rollback.sql`
      (`extract_ddl`) y verificar que coincide con el script 01.
- [ ] 2.2 Aplicar `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/pendientes/apt-bonificaciones-02-subgrupo.sql`
      en DESARROLLO (flujo de `jkmate-apply`). Verificar `RDB$VALID_BLR = 1` y 28 salidas, con `SUBGRUPO
      VARCHAR(80)` en la última posición.
- [ ] 2.3 Verificar los escenarios de la spec
      `proc_listado_bonifica_contables/reporte-bonificaciones-detalle-articulo` en DESARROLLO, con el mismo
      rango de fechas antes (rollback 02) y después: (a) misma cantidad de filas y mismas 27 salidas;
      (b) `SUBGRUPO` = `SUBGRUPOS.DESCRIPCION` del artículo de `CONCEPTO` en filas del bloque 1 (NC de
      bonificación) y del bloque 2 (NC de imputación), comparando contra un `SELECT` directo de
      `DET_COMPROBANTES` + `ARTICULOS` + `SUBGRUPOS` para una NC de cada bloque; (c) si hay algún artículo
      sin `COD_SUBGRUPO`, su fila sale con `SUBGRUPO` `NULL`. Dejar el resultado anotado en el encabezado
      del script aplicado.

## 3. Testing

- [ ] 3.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario JK3
      (`JKMT_DONDE_SE_USA` sin consumidores), así que no hay formulario en `playwright/formularios.json`
      que lo cubra; la verificación es la de 1.3 y 2.3 sobre el SP.
- [ ] 3.2 Verificación manual: el desarrollador confirma desde dónde se ejecuta el Reporte de Bonificaciones
      (pregunta abierta de design.md) y, una vez en producción, que la columna `SUBGRUPO` aparece en la
      salida que usa el cliente (captura o descripción explícita).

## Workflow follow-up

- Pase a tepic-prod por el repositorio de migraciones (ClienteFlutterMigraciones) al archivar.
- Change aparte para el número de factura ligada a la NC, cuando el cliente responda.
