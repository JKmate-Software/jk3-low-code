-- Change: dm-ticket-73413-baja-solicitud-sin-integrantes | Task: 2.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-12
-- Macro SOLEDOBAJA: estado de deuda (ESTADOS_DEUDAS, ACTIVA = 0) con el que PROC_LLAMADA_A_SERVICIO_SEP da de baja la
-- solicitud de servicio social (CONFIG_CUOTAS_PERIODICAS) que queda sin integrantes activos.
-- Se da de alta SIN valor: se configura por base desde Configuración General (Plenitud: 5000).
-- COD_CONFIGURACION lo asigna el trigger CRE_CONFIGURACION_GENERAL.
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'SOLEDOBAJA';

INSERT INTO CONFIGURACION_GENERAL (MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_BOOLEANO,
  TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO)
SELECT 'MOD_VENTAS', 'Estado baja solicitud sin integrantes',
  'Estado con el que se da de baja la solicitud de servicio social que queda sin integrantes activos al convertir una llamada en servicio de sepelio',
  'Numérico', 0, 'ESTADOS_DEUDAS', 'COD_ESTADO_DEUDA', 'ESTADO', 'SOLEDOBAJA'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'SOLEDOBAJA');
