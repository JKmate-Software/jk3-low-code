-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCION
-- Base destino: DESARROLLO | Change: openspec/changes/fl-tarea-6606-moneda-reparto-cobertura
-- Limpieza: DELETE FROM COBERTURAS_ARTICULOS_FACTURAR WHERE COD_COBERTURA = 1167 AND COD_ARTICULO = 'SERVI01';
-- Idempotente: reejecutable (UPDATE OR INSERT).
--
-- Arma el caso del CASO 1W con moneda: la cobertura 1167 (COD_MONEDA 3, cotizacion hoy 39000, entidad
-- 2910) tiene un solo articulo (SERV1017, MONTO 12.75 UF, DESCUENTO 0). Se le agrega un segundo articulo
-- con descuento en moneda local, para que LIST_COBERTURA_ART_A_FACTURAR proporcione entre dos articulos.
-- Servicio de referencia: 60652 orden 1 (convertido desde la llamada 1696). MONTO_CUBRE 497250,
-- DESCUENTO 0. La cotizacion del peso sale de DATOS_MONEDA(3, CURRENT_DATE).
--
-- Esperado con el change (SELECT * FROM LIST_COBERTURA_ART_A_FACTURAR(1, 60652)), CASO '1W':
--   SERV1017: MONTO_DETALLE 497250, TOTAL_ARTICULO ~384986.47
--   SERVI01 : MONTO_DETALLE 145000 (5 * 39000 - 50000), TOTAL_ARTICULO ~112263.53
--   SUMA_DETALLE 642250; suma de TOTAL_ARTICULO = 497250
-- Antes del change (peso mezclado): SERV1017 no se devuelve (TOTAL_ARTICULO -126.84) y SERVI01
-- recibe ~497376.84, mas que el monto cubierto.
-- Los valores suponen que MONTO_CUBRE de 60652/1 sigue en 497250 y que la cotizacion de hoy de la
-- moneda 3 sigue en 39000: verificarlos antes de comparar.

UPDATE OR INSERT INTO COBERTURAS_ARTICULOS_FACTURAR (COD_COBERTURA, COD_ARTICULO, MONTO, DESCUENTO)
VALUES (1167, 'SERVI01', 5, 50000)
MATCHING (COD_COBERTURA, COD_ARTICULO);
