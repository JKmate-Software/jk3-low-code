-- Base destino: valles-unidos-test (copia de testing de Valles Unidos). NO es un script de db-scripts/:
-- lo corre el desarrollador a mano en esa base; no se aplica en DESARROLLO ni en produccion.
-- Contexto: exploracion crm-liberador-mantencion-buscador-propuesta (2026-11-02).
--
-- PROC_GRABAR_PROPUESTA_MOV, al vender un contrato de tipo liberador de mantencion con propuesta
-- relacionada, da de baja la cuota periodica con COD_ESTADO_DEUDA = macro EDOBAJALIB.
-- En valles-unidos-test esa macro no existe (la baja quedaria con estado NULL).
-- Se carga con 26 = "PERPETUA", el estado que ya se usa a mano para estas bajas (119 casos).
--
-- Estado previo verificado: SELECT * FROM CONFIGURACION_GENERAL WHERE MACRO = 'EDOBAJALIB' -> sin filas.
-- COD_CONFIGURACION lo asigna el trigger CRE_CONFIGURACION_GENERAL (GEN_CONFIGURACION_GENERAL).
-- Idempotente: si la macro ya existiera, solo actualiza el valor.

UPDATE OR INSERT INTO CONFIGURACION_GENERAL
  (MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_BOOLEANO, MACRO, VALOR_NUMERICO)
VALUES
  ('MOD_PARQUE', 'Estado deuda baja por liberador', 'Estado de deuda con que se da de baja la cuota periodica al vender un contrato liberador de mantencion',
   'Numérico', 0, 'EDOBAJALIB', 26)
MATCHING (MACRO);

COMMIT;

-- Verificacion:
-- SELECT COD_CONFIGURACION, MACRO, VALOR_NUMERICO FROM CONFIGURACION_GENERAL WHERE MACRO = 'EDOBAJALIB';

-- Rollback (la macro no existia antes):
-- DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'EDOBAJALIB';
-- COMMIT;
