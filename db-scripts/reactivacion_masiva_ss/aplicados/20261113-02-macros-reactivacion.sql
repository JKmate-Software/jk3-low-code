-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Macros de la reactivacion masiva de solicitudes (formulario abm/reactivacion_masiva_ss).
--   ESTREACORI: estados de baja que se pueden reactivar, lista de COD_ESTADO_DEUDA separada por comas
--               (en Plenitud: 2008,5000). Sin valor, el analisis no se ejecuta.
--   ESTREACDES: estado al que pasa la solicitud reactivada (en Plenitud: 1). Debe ser un estado con ACTIVA = 1.
-- Se insertan sin valor: cada base las configura. Idempotente: no inserta si la macro ya existe.
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO IN ('ESTREACORI', 'ESTREACDES');

INSERT INTO CONFIGURACION_GENERAL (
  MODULO, ETIQUETA, TIPO_DATO, VALOR_BOOLEANO, VALOR_CARACTER, MACRO
)
SELECT
  'MOD_VENTAS', 'Estados de baja reactivables (separados por coma)', 'Caracter', 0, NULL, 'ESTREACORI'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'ESTREACORI');

INSERT INTO CONFIGURACION_GENERAL (
  MODULO, ETIQUETA, TIPO_DATO, VALOR_BOOLEANO, VALOR_NUMERICO,
  TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO
)
SELECT
  'MOD_VENTAS', 'Estado de la solicitud reactivada', 'Numérico', 0, NULL,
  'ESTADOS_DEUDAS', 'COD_ESTADO_DEUDA', 'ESTADO', 'ESTREACDES'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'ESTREACDES');
