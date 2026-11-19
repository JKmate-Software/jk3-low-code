-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Tarea 6831 | Ticket 73822
-- Respaldo de pendientes/01-articulos_cpro_excel.sql. Estado de tepic-prod relevado el 2026-11-18
--   (la task 1.1 lo vuelve a relevar antes de aplicar; si cambio, actualizar este archivo primero):
--     CPRO-0002: 'Gravado', (1, 77, 77, 1)
--     CPRO-0003: 'Gravado', (55, 102, 102, 1)
--     CPRO-0004: 'No gravado', sin filas en ARTICULOS_TIPOS_ALICUOTAS
-- Base: tepic-prod (firebird-clientes). Idempotente.

UPDATE ARTICULOS SET CONDICION_IMPUESTO_VENTA = 'Gravado'
WHERE COD_ARTICULO IN ('CPRO-0002', 'CPRO-0003');

UPDATE ARTICULOS SET CONDICION_IMPUESTO_VENTA = 'No gravado'
WHERE COD_ARTICULO = 'CPRO-0004';

DELETE FROM ARTICULOS_TIPOS_ALICUOTAS
WHERE COD_ARTICULO IN ('CPRO-0002', 'CPRO-0003', 'CPRO-0004');

INSERT INTO ARTICULOS_TIPOS_ALICUOTAS (COD_ARTICULO, COD_TIPO_ALICUOTA, COD_ALICUOTA_COMPRA, COD_ALICUOTA_VENTA,
  LIQUIDA_AUTOMATICAMENTE)
VALUES ('CPRO-0002', 1, 77, 77, 1);

INSERT INTO ARTICULOS_TIPOS_ALICUOTAS (COD_ARTICULO, COD_TIPO_ALICUOTA, COD_ALICUOTA_COMPRA, COD_ALICUOTA_VENTA,
  LIQUIDA_AUTOMATICAMENTE)
VALUES ('CPRO-0003', 55, 102, 102, 1);
