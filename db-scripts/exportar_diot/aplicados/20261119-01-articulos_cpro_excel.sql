-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Task: 1.2 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-19
-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Tarea 6831 | Ticket 73822
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador
--   (design.md D1). No se aplica en DESARROLLO.
-- Que hace: deja la configuracion de IVA de los conceptos de construccion como la planilla
--   workspace/Correcion Construccion.xlsx (columna TASA; design.md D2):
--     CPRO-0002 (pasto): 0% (alicuota 102, tipo 55). Hoy 16% (1, 77).
--     CPRO-0003 (tierra negra): 16% (alicuota 77, tipo 1). Hoy 0% (55, 102).
--     CPRO-0004 (construccion criptas): 16% (alicuota 77, tipo 1). Hoy 'No gravado' sin alicuota.
--   CPRO-0001, CPRO-0009 y CPRO-0012 ya estan al 16%: no se tocan.
--   Cada articulo queda 'Gravado' con una UNICA fila en ARTICULOS_TIPOS_ALICUOTAS.
-- Destructivo (UPDATE/DELETE de datos existentes). Respaldo:
--   rollback/tepic-prod-01-articulos_cpro_excel-rollback.sql
-- Idempotente.

UPDATE ARTICULOS SET CONDICION_IMPUESTO_VENTA = 'Gravado'
WHERE COD_ARTICULO IN ('CPRO-0002', 'CPRO-0003', 'CPRO-0004');

DELETE FROM ARTICULOS_TIPOS_ALICUOTAS
WHERE COD_ARTICULO IN ('CPRO-0002', 'CPRO-0003', 'CPRO-0004');

INSERT INTO ARTICULOS_TIPOS_ALICUOTAS (COD_ARTICULO, COD_TIPO_ALICUOTA, COD_ALICUOTA_COMPRA, COD_ALICUOTA_VENTA,
  LIQUIDA_AUTOMATICAMENTE)
VALUES ('CPRO-0002', 55, 102, 102, 1);

INSERT INTO ARTICULOS_TIPOS_ALICUOTAS (COD_ARTICULO, COD_TIPO_ALICUOTA, COD_ALICUOTA_COMPRA, COD_ALICUOTA_VENTA,
  LIQUIDA_AUTOMATICAMENTE)
VALUES ('CPRO-0003', 1, 77, 77, 1);

INSERT INTO ARTICULOS_TIPOS_ALICUOTAS (COD_ARTICULO, COD_TIPO_ALICUOTA, COD_ALICUOTA_COMPRA, COD_ALICUOTA_VENTA,
  LIQUIDA_AUTOMATICAMENTE)
VALUES ('CPRO-0004', 1, 77, 77, 1);
