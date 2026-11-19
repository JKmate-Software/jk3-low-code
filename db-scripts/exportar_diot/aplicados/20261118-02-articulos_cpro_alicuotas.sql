-- Change: apt-tarea-6831-diot-comprobante-construccion | Task: 1.2 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-18
-- Change: apt-tarea-6831-diot-comprobante-construccion | Tarea 6831 | Ticket 73822
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador
--   (design.md D1). No se aplica en DESARROLLO.
-- Que hace: configura la condicion de IVA de los articulos de construccion segun la planilla del cliente
--   (workspace/D-6831/Articulos de construcción.ods; design.md D7):
--     16% (alicuota 77, tipo 1): CPRO-0001, 0002, 0004, 0005, 0006, 0007, 0008, 0009, 0010, 0011, 0012.
--     0%  (alicuota 102, tipo 55, como CAFE-0909): CPRO-0003.
--   Cada articulo queda 'Gravado' con una UNICA fila en ARTICULOS_TIPOS_ALICUOTAS.
-- Destructivo (UPDATE/DELETE de datos existentes). Respaldo:
--   rollback/tepic-prod-02-articulos_cpro_alicuotas-rollback.sql
-- Idempotente.

UPDATE ARTICULOS SET CONDICION_IMPUESTO_VENTA = 'Gravado'
WHERE COD_ARTICULO IN ('CPRO-0001', 'CPRO-0002', 'CPRO-0003', 'CPRO-0004', 'CPRO-0005', 'CPRO-0006',
  'CPRO-0007', 'CPRO-0008', 'CPRO-0009', 'CPRO-0010', 'CPRO-0011', 'CPRO-0012');

DELETE FROM ARTICULOS_TIPOS_ALICUOTAS
WHERE COD_ARTICULO IN ('CPRO-0001', 'CPRO-0002', 'CPRO-0003', 'CPRO-0004', 'CPRO-0005', 'CPRO-0006',
  'CPRO-0007', 'CPRO-0008', 'CPRO-0009', 'CPRO-0010', 'CPRO-0011', 'CPRO-0012');

INSERT INTO ARTICULOS_TIPOS_ALICUOTAS (COD_ARTICULO, COD_TIPO_ALICUOTA, COD_ALICUOTA_COMPRA, COD_ALICUOTA_VENTA, LIQUIDA_AUTOMATICAMENTE)
SELECT A.COD_ARTICULO, 1, 77, 77, 1
FROM ARTICULOS A
WHERE A.COD_ARTICULO IN ('CPRO-0001', 'CPRO-0002', 'CPRO-0004', 'CPRO-0005', 'CPRO-0006', 'CPRO-0007',
  'CPRO-0008', 'CPRO-0009', 'CPRO-0010', 'CPRO-0011', 'CPRO-0012');

INSERT INTO ARTICULOS_TIPOS_ALICUOTAS (COD_ARTICULO, COD_TIPO_ALICUOTA, COD_ALICUOTA_COMPRA, COD_ALICUOTA_VENTA, LIQUIDA_AUTOMATICAMENTE)
SELECT A.COD_ARTICULO, 55, 102, 102, 1
FROM ARTICULOS A
WHERE A.COD_ARTICULO = 'CPRO-0003';
