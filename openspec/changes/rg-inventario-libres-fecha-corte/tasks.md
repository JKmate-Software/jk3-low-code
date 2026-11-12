## 1. Respaldo

- [ ] 1.1 Extraer el DDL actual de `PROC_GET_INVENTARIO_MANZANA` en DESARROLLO (`extract_ddl` de
      `jk3-DESARROLLO`, o `RDB$PROCEDURE_SOURCE` + `RDB$PROCEDURE_PARAMETERS` por
      `firebird-desarrollo`) y guardarlo, envuelto en `SET TERM`, en
      `db-scripts/inventario_jardines/rollback/inventario-libres-fecha-corte-rollback.sql`.
      Verificar que el respaldo tiene la versión por estado actual copiada de Tepic producción (bloque
      "Libres: se cuentan por estado real de la parcela") y la firma completa.

## 2. Stored procedure

- [ ] 2.1 Aplicar `db-scripts/inventario_jardines/pendientes/inventario-libres-fecha-corte.sql`
      (`CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA`) en DESARROLLO, según el flujo de
      `db-scripts/README.md`. Verificar con `RDB$PROCEDURE_SOURCE` que el cuerpo contiene el bloque
      "Libres al corte" y que `RDB$PROCEDURE_PARAMETERS` mantiene los 2 parámetros de entrada y los 11
      de salida. Nota: además de los libres, el script pone `VENDIDAS_CONSTRUIDAS` y
      `LIBRES_CONSTRUIDAS` en 0 cuando no hay filas (antes quedaban en NULL).
- [ ] 2.2 En DESARROLLO, correr `SELECT * FROM PROC_GET_INVENTARIO_MANZANA(NULL, CURRENT_DATE)` y
      verificar que por cada jardín `VENDIDAS_TOTAL + LIBRES_TOTAL <= CAPACIDAD_TOTAL`, que
      `LIBRES_SIN_CONSTRUIR = LIBRES_TOTAL - LIBRES_CONSTRUIDAS` y que responde en un tiempo
      comparable al de antes del cambio.

## 3. Verificación contra datos de Tepic

- [ ] 3.1 El desarrollador aplica el mismo script a mano en `tepic-or-test` (fuera del flujo de
      `db-scripts/`; no mueve el archivo a `aplicados/`). Verificar con
      `PROC_GET_INVENTARIO_MANZANA(1000602, '2026-10-31')` que ETERNIDAD da `LIBRES_TOTAL = 1349` y
      `VENDIDAS_TOTAL = 0` (escenario del ticket #75347).
- [ ] 3.2 En `tepic-or-test`, con corte a la fecha actual, verificar que ALCATRAZ
      (`P_COD_MANZANA = 1000488`) sigue sin contar como libres las parcelas no vendibles sin
      contrato (7 libres, o 7 menos las LIBRE con contrato vigente) y que ROBLE, TULIPAN y JAZMIN
      dan los libres por estado (7, 45 y 3), salvo las LIBRE con contrato vigente, que pasan a
      vendidas.
- [ ] 3.3 Revisar que el evento `BTNEXPORTAR_CLICK` (control `btnExportar`) no necesita cambios: usa
      los mismos campos de salida. Verificar leyendo
      `JK3-ADA/Forms/111741673-inventario_jardines/eventos/111741673-1117411890-BTNEXPORTAR_CLICK.js`.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 `inventario_jardines` ya está en `playwright/formularios.json`: el smoke genérico lo cubre
      sin spec nuevo. Correr `npm test -- -g "inventario_jardines"` y verificar que pasa.

## 5. Testing con Claude in Chrome

- [ ] 5.1 Contra la instancia de Tepic de testing, abrir el formulario Inventario de Criptas por
      Jardines, generar el reporte con corte al 31/10/2026 para ETERNIDAD y confirmar que "Libres para
      la venta" muestra 1349. Exportar con `btnExportar` y confirmar el mismo valor.

## 6. Verificación manual

- [ ] 6.1 El desarrollador confirma, con captura del reporte al 31/10/2026, que ETERNIDAD muestra
      capacidad 1349 y libres 1349 en la base de Tepic donde se aplicó el script.
