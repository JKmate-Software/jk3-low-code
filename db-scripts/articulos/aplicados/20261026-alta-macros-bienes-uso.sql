-- Change: rg-articulos-bienes-uso-nif-empleado-residual | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-26
-- Change: rg-articulos-bienes-uso-nif-empleado-residual | Task: 1.1 | Tarea D-6392 / Ticket #74907
-- Alta de dos macros de CONFIGURACION_GENERAL para la agrupacion "Bienes de uso" del ABM Articulos:
--   BUUSANIF  (Logico)   : 1 = la base usa Normas Internacionales (NIF) en bienes de uso; 0 = no.
--   BUPORCRES (Numerico) : porcentaje del precio de compra que se toma como Valor Residual en el alta
--                          de un bien de uso. NULL/0 = sin calculo automatico.
-- En DESARROLLO quedan con el comportamiento actual (BUUSANIF = 1, BUPORCRES = NULL).
-- En la base del cliente (INMOBILIARIA DE CORTES) se setean BUUSANIF = 0 y BUPORCRES = 1 (fuera de
-- este flujo, que solo aplica en DESARROLLO).
-- MACRO es VARCHAR(10): BUUSANIF (8) y BUPORCRES (9) entran.
-- COD_CONFIGURACION se deja NULL: lo asigna el trigger CRE_CONFIGURACION_GENERAL (GEN_CONFIGURACION_GENERAL).
-- Idempotente: cada INSERT solo inserta si la macro no existe.
-- No destructivo (INSERT de catalogo nuevo) -> sin rollback aparte. Inverso:
--   DELETE FROM CONFIGURACION_GENERAL WHERE MACRO IN ('BUUSANIF', 'BUPORCRES');

INSERT INTO CONFIGURACION_GENERAL
  (COD_CONFIGURACION, MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_CARACTER, VALOR_FECHA, VALOR_BOOLEANO,
   TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO, VALOR_ENTERO, VALOR_NUMERICO, VALOR_HORA)
SELECT NULL, 'MOD_CENTRA', 'Bienes de uso: usa Normas Internacionales (NIF)',
       'Si vale 0, el ABM Articulos oculta la seccion Normas Internacionales en Bienes de uso y no exige vida util ni periodo de amortizacion NIF.',
       'Lógico', NULL, NULL, 1, NULL, NULL, NULL, 'BUUSANIF', NULL, NULL, NULL
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL WHERE MACRO = 'BUUSANIF');

INSERT INTO CONFIGURACION_GENERAL
  (COD_CONFIGURACION, MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_CARACTER, VALOR_FECHA, VALOR_BOOLEANO,
   TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO, VALOR_ENTERO, VALOR_NUMERICO, VALOR_HORA)
SELECT NULL, 'MOD_CENTRA', 'Bienes de uso: % valor residual',
       'Porcentaje del precio de compra que el ABM Articulos asigna como Valor Residual (no editable) en el alta de un bien de uso. Vacio o 0 = carga manual.',
       'Numérico', NULL, NULL, 0, NULL, NULL, NULL, 'BUPORCRES', NULL, NULL, NULL
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL WHERE MACRO = 'BUPORCRES');
