-- Change: dm-crm-cotizacion-edad-titular-sucursal | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-26
-- Macro CRMEDADTIT: edad minima del titular (primer integrante) para cotizar en abm/crm_cotizacion_productos.
-- VALOR_ENTERO 0 o NULL = sin validacion. Mismo patron que CATM_MODCU. Idempotente: no inserta si ya existe.
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'CRMEDADTIT';

INSERT INTO CONFIGURACION_GENERAL (
  MODULO, ETIQUETA, TIPO_DATO, VALOR_BOOLEANO, VALOR_ENTERO, MACRO
)
SELECT
  'MOD_VENTAS', 'CRM edad minima del titular para cotizar', 'Entero', 0, 18, 'CRMEDADTIT'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'CRMEDADTIT');
