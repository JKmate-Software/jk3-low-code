-- Change: dm-ticket-75335-reactivacion-contacto | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Change: dm-ticket-75335-reactivacion-contacto | Ticket #75335
-- Macro CATM_REACM: categoria de mensaje (CAT_MENSAJE) con la que la reactivacion masiva de solicitudes
-- (abm/reactivacion_masiva_ss) registra cada solicitud reactivada como contacto del titular (MENSAJES_CLIENTES).
-- VALOR_ENTERO NULL = el analisis y el proceso no se ejecutan (en Plenitud: 2177 REACTIVACION MASIVA DE CONTRATOS).
-- Mismo patron que CATM_MODCU. Idempotente: no inserta si la macro ya existe.
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'CATM_REACM';

INSERT INTO CONFIGURACION_GENERAL (
  MODULO, ETIQUETA, TIPO_DATO, VALOR_BOOLEANO, VALOR_ENTERO,
  TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO
)
SELECT
  'MOD_VENTAS', 'Categoria de mensaje para reactivacion masiva', 'Entero', 0, NULL,
  'CAT_MENSAJE', 'COD_CATEGORIA_MENSAJE', 'CATEGORIA', 'CATM_REACM'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'CATM_REACM');
