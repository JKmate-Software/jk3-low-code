# Tasks

## 1. Traer a DESARROLLO la versiÃ³n de producciÃ³n

- [x] 1.1 Extraer la versiÃ³n actual de `PROC_LISTADO_BONIFICA_CONTABLES` en DESARROLLO (`extract_ddl` de
      `jk3-TEPIC`, envuelto en `SET TERM`) a
      `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/rollback/apt-bonificaciones-01-sync-prod-rollback.sql`;
      verificar que tenga 23 salidas y el bloque `CUOTAS_PERIODICAS`.
- [x] 1.2 Verificar que tepic-prod no cambiÃ³ desde la propuesta: `SELECT CHAR_LENGTH(RDB$PROCEDURE_SOURCE)
      FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LISTADO_BONIFICA_CONTABLES'` con
      `firebird-clientes` (`base: tepic-prod`) devuelve 8190. Si no, regenerar
      `pendientes/apt-bonificaciones-01-sync-prod.sql` desde la fuente nueva antes de seguir.
- [x] 1.3 Aplicar `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/pendientes/apt-bonificaciones-01-sync-prod.sql`
      en DESARROLLO (flujo de `jkmate-apply`, con confirmaciÃ³n). Verificar: `RDB$VALID_BLR = 1`, 2 entradas y
      27 salidas con los mismos nombres y tipos que en tepic-prod (`RDB$PROCEDURE_PARAMETERS` en ambas bases),
      y que `SELECT COUNT(*) FROM PROC_LISTADO_BONIFICA_CONTABLES('<desde>', '<hasta>')` sobre un mes con
      NC en DESARROLLO devuelve filas en los dos bloques (incluye el literal `'Nota de crÃ©dito'`).

## 2. Agregar la salida SUBGRUPO

- [x] 2.1 Respaldar el estado posterior a 1.3 en
      `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/rollback/apt-bonificaciones-02-subgrupo-rollback.sql`
      (`extract_ddl`) y verificar que coincide con el script 01.
- [x] 2.2 Aplicar `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/pendientes/apt-bonificaciones-02-subgrupo.sql`
      en DESARROLLO (flujo de `jkmate-apply`). Verificar `RDB$VALID_BLR = 1` y 28 salidas, con `SUBGRUPO
      VARCHAR(80)` en la Ãºltima posiciÃ³n.
- [x] 2.3 Verificar los escenarios de la spec
      `proc_listado_bonifica_contables/reporte-bonificaciones-detalle-articulo` en DESARROLLO, con el mismo
      rango de fechas antes (rollback 02) y despuÃ©s: (a) misma cantidad de filas y mismas 27 salidas;
      (b) `SUBGRUPO` = `SUBGRUPOS.DESCRIPCION` del artÃ­culo de `CONCEPTO` en filas del bloque 1 (NC de
      bonificaciÃ³n) y del bloque 2 (NC de imputaciÃ³n), comparando contra un `SELECT` directo de
      `DET_COMPROBANTES` + `ARTICULOS` + `SUBGRUPOS` para una NC de cada bloque; (c) si hay algÃºn artÃ­culo
      sin `COD_SUBGRUPO`, su fila sale con `SUBGRUPO` `NULL`. Dejar el resultado anotado en el encabezado
      del script aplicado.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): no aplica. El change no toca ningÃºn formulario JK3
      (`JKMT_DONDE_SE_USA` sin consumidores), asÃ­ que no hay formulario en `playwright/formularios.json`
      que lo cubra; la verificaciÃ³n es la de 1.3 y 2.3 sobre el SP.
- [x] 3.2 Verificar por consulta que el SP devuelve el subgrupo: `SELECT FIRST 10 FECHA, NRO_NOTA_CRE, TIPO_NC,
      CONCEPTO, SUBGRUPO ... FROM PROC_LISTADO_BONIFICA_CONTABLES('2026-11-01', '2026-11-30')` en DESARROLLO
      devuelve `SUBGRUPO` cargado en NC de cancelación (bloque 2, ej. N-C000-00000451: ATAUD BASICO → FERETRO
      BASICO) y de pronto pago (bloque 1, ej. N-0002-00006641: ATAUD FINO MADERA → FERETRO FINO MADERA).
      La visualización de la columna en el reporte queda fuera de este change (otro change, otro responsable).

## Workflow follow-up

- Pase a tepic-prod por el repositorio de migraciones (ClienteFlutterMigraciones) al archivar.
- Mostrar la columna `SUBGRUPO` en el reporte: otro change, a cargo de otra persona.
- Change aparte para el nÃºmero de factura ligada a la NC, cuando el cliente responda.
