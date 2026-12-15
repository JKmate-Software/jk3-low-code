-- Change: apt-tarea-6951-estconparu-estado-contrato | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/*
  Crea la macro ESTCONPARU (estado de contrato parcialmente utilizado) = 2001 PARCIALMENTE OTORGADO.
  La leen CARGAR_INHUMACION_DE_EXTIN_WEB (con PRJ_TEPIC: sin ella graba COD_ESTADO_CONTRATO NULL) y
  PROC_LLAMADA_A_SERVICIO_SEP (sin ella cae a ESTUTICONT = 2000).
  Mismo formato que ESTUTICONT. COD_CONFIGURACION lo asigna CRE_CONFIGURACION_GENERAL.
  Idempotente: no inserta si la macro ya existe. 1 sentencia.
  Bases: DESARROLLO (jkmate-apply) y tepic-prod (excepcion trabajo-en-tepic-prod, ok aparte).
  Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'ESTCONPARU';
*/

INSERT INTO CONFIGURACION_GENERAL (MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_BOOLEANO,
  TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO, VALOR_NUMERICO)
SELECT 'MOD_VENTAS', 'Estado Contrato Parcialmente Utilizado',
  'Estado con el que se marca un Contrato con lugares ocupados y otros disponibles',
  (SELECT C.TIPO_DATO FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'ESTUTICONT'), 0,
  'ESTADOS_CONTRATOS', 'COD_ESTADO_CONTRATO', 'ESTADO', 'ESTCONPARU', 2001
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'ESTCONPARU');
