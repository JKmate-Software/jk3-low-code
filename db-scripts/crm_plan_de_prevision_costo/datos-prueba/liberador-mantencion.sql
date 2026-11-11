-- Change: dm-crm-liberador-mantencion-buscador-propuesta | Task: 2.4 | Base: desarrollo | DATOS DE PRUEBA (descartable)
-- No pasa a aplicados/. Solo para probar en DESARROLLO el circuito liberador de mantencion.
--
-- 1. Marca el tipo de contrato 21 ("INNOMINADOS 8 DE MARZO", categoria Basico; lo usa el plan
--    PLANES_MOV 8) como liberador de mantencion. Estado previo verificado el 2026-11-02:
--    ES_LIBERADOR_MANTENCION = NULL.
-- 2. Carga la macro EDOBAJALIB con 92 ("UTILIZADO", inactivo). En DESARROLLO no existe un estado
--    "PERPETUA" (el 26 es "IN"); en Valles Unidos el valor es 26 y va por
--    docs/explorations/crm-liberador-mantencion-EDOBAJALIB-valles-unidos-test.sql.
--    Estado previo verificado el 2026-11-02: la macro no existe.

UPDATE TIPOS_CONTRATOS SET ES_LIBERADOR_MANTENCION = 1 WHERE COD_TIPO_CONTRATO = 21;

UPDATE OR INSERT INTO CONFIGURACION_GENERAL
  (MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_BOOLEANO, MACRO, VALOR_NUMERICO)
VALUES
  ('MOD_PARQUE', 'Estado deuda baja por liberador',
   'Estado de deuda con que se da de baja la cuota periodica al vender un contrato liberador de mantencion',
   'Numérico', 0, 'EDOBAJALIB', 92)
MATCHING (MACRO);

-- Revertir:
-- UPDATE TIPOS_CONTRATOS SET ES_LIBERADOR_MANTENCION = NULL WHERE COD_TIPO_CONTRATO = 21;
-- DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'EDOBAJALIB';
