-- Change: dm-ticket-75480-crm-sin-observacion-en-mensajes | Tarea JKmate #6975 | Ticket JKmate #75480
-- Objeto: CONFIGURACION_GENERAL, alta de la macro CRM_COMERC (comercializadora por defecto del CRM).
-- Idempotente: no inserta si la macro ya existe. Sin valor en DESARROLLO (la comercializadora queda NULL).
-- Mismo formato que CRM_CAT y CRM_ASIP (MOD_VENTAS, Entero).
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'CRM_COMERC';

INSERT INTO CONFIGURACION_GENERAL (
  COD_CONFIGURACION, MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_BOOLEANO, MACRO, VALOR_ENTERO
)
SELECT
  GEN_ID(GEN_CONFIGURACION_GENERAL, 1), 'MOD_VENTAS', 'CRM Comercializadora por defecto',
  'Comercializadora (COD_ENTIDAD) que usa MM_PROC_SET_PROSPECCION_MOVILB2 cuando la gestión llega sin pilar de prospección. Sin valor queda NULL.',
  'Entero', 0, 'CRM_COMERC', NULL
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL CG WHERE CG.MACRO = 'CRM_COMERC');
