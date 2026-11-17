-- Rollback de pendientes/02-articulos_cpro_alicuotas.sql
-- Change: apt-tarea-6831-diot-comprobante-construccion | Base: tepic-prod
-- Estado previo relevado en tepic-prod el 2026-11-17 (antes del change): ningun articulo CPRO tenia filas en
--   ARTICULOS_TIPOS_ALICUOTAS, y CONDICION_IMPUESTO_VENTA era la que se restaura abajo.
-- La task 1.2 vuelve a relevarlo inmediatamente antes de aplicar; si difiere, se actualiza este archivo.

DELETE FROM ARTICULOS_TIPOS_ALICUOTAS
WHERE COD_ARTICULO IN ('CPRO-0001', 'CPRO-0002', 'CPRO-0003', 'CPRO-0004', 'CPRO-0005', 'CPRO-0006',
  'CPRO-0007', 'CPRO-0008', 'CPRO-0009', 'CPRO-0010', 'CPRO-0011', 'CPRO-0012');

UPDATE ARTICULOS SET CONDICION_IMPUESTO_VENTA = 'No gravado' WHERE COD_ARTICULO = 'CPRO-0001';
UPDATE ARTICULOS SET CONDICION_IMPUESTO_VENTA = 'Gravado'
WHERE COD_ARTICULO IN ('CPRO-0004', 'CPRO-0005', 'CPRO-0007', 'CPRO-0011');
UPDATE ARTICULOS SET CONDICION_IMPUESTO_VENTA = 'Exento'
WHERE COD_ARTICULO IN ('CPRO-0002', 'CPRO-0003', 'CPRO-0006', 'CPRO-0008', 'CPRO-0009', 'CPRO-0010', 'CPRO-0012');
