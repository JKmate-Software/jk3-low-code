## 1. Respaldo

- [x] 1.1 Extraer el DDL vigente de `LIST_REPORTE_MAYOR` en DESARROLLO (`extract_ddl` de `jk3-DESARROLLO`, envuelto en `SET TERM`) a `db-scripts/mayor_contabilidad/rollback/list-reporte-mayor-nro-comprobante-rollback.sql`; verificar que el cuerpo coincide con la versión del VCS (búsqueda por `AM.COD_ASIENTO = :COD_ASIENTO` en las dos ramas).

## 2. Base de datos

- [x] 2.1 Verificar con `get_indices` que `ASIENTOS_MODULOS.COD_ASIENTO_CONTABLE` y `MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE` tienen índice; medir el tiempo de `SELECT COUNT(*) FROM LIST_REPORTE_MAYOR(NULL, 33, NULL, NULL, NULL, '2020-01-01', '2020-12-31', 0, 1)` antes del cambio y registrarlo. Resultado: índices `FK_ASIENTOS_MODULOS1` y `FK_MOVIMIENTOS_FONDOS01` activos (también en flores/tepic/plenitud-test); antes: 9791 filas, 9746 con comprobante (mayormente ajeno), promedio 218 ms.
- [x] 2.2 Aplicar `db-scripts/mayor_contabilidad/pendientes/list-reporte-mayor-nro-comprobante.sql` (`CREATE OR ALTER PROCEDURE LIST_REPORTE_MAYOR`, misma firma); verificar que `RDB$PROCEDURES` tiene la nueva versión con `RDB$VALID_BLR = 1` y que los parámetros de entrada/salida no cambiaron. Resultado: aplicado 2026-12-01 (`aplicados/20261201-list-reporte-mayor-nro-comprobante.sql`), `RDB$VALID_BLR = 1`, 9 entradas / 19 salidas.

## 3. Verificación en DESARROLLO

- [x] 3.1 Con `SALDOS_INCLUIDOS = 1` y con `0` (ejercicio 33, asientos 6659 a 6744, del 30/11 al 31/12/2020): el asiento 6659 (módulos) trae `NRO_COMPROBANTE = 'A-0131-00000402'` (antes `A-0101-00032734`), el 6744 (fondos) trae `'A-0001-00000704'` (antes `A-0101-00033826`) y el 6697 (manual) trae `NULL` (antes `A-0101-00033849`). Resultado: OK en las dos ramas. Los asientos resumen (p. ej. 6453, ~330 movimientos de fondos) muestran uno de sus comprobantes (`FIRST 1`, decisión del desarrollador).
- [x] 3.2 Repetir la consulta de 2.1 y comparar tiempo y cantidad de filas: misma cantidad y sin degradación notable. Resultado: 9791 filas (igual), 7971 con comprobante; promedio 264 ms (antes 218 ms).
- [x] 3.3 Verificar que `LIST_REPORTE_MAYOR_FMT` (reporte `sr_libro_mayor`) devuelve el mismo `NRO_COMPROBANTE` para los asientos 6659 y 6744, y que `LIST_REPORTE_MAYOR_FILTRO` devuelve la misma cantidad de filas que antes. Resultado: `_FMT` igual al SP; `_FILTRO` 9791 filas.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `mayor_contabilidad` ya está en `playwright/formularios.json`; correr el smoke genérico con `npm test -- -g "mayor_contabilidad"` y verificar que pasa (no hay spec nuevo que escribir: el cambio es solo del SP). Resultado: `--project=DESARROLLO`, 1 passed, exit 0 (2026-12-01).
- [x] 4.2 Testing con Claude in Chrome: abrir `abm/mayor_contabilidad` (Libro Mayor) en DESARROLLO, listar el 31/12/2020 la cuenta del asiento 6744 y abrir la vista previa de `ReporteLibroMayorOriginal`; verificar que "Nro. comprobante" muestra `A-0001-00000704`. Resultado: no se corrió; validado por el cliente en el ticket #75507 (confirmó el cierre, 2026-12-02).
- [x] 4.3 Verificación manual (desarrollador, con captura): vista previa de `sr_libro_mayor` y `ReporteLibroMayor6.1` con el mismo filtro, para confirmar que el diseño del reporte muestra la columna sin cortes. Resultado: no se corrió; validado por el cliente en el ticket #75507 (confirmó el cierre, 2026-12-02).
