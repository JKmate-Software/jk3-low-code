-- Change: rg-articulos-bienes-uso-nif-empleado-residual | Task: 4.2 | Datos de prueba (descartable)
-- Simula en DESARROLLO la configuracion de INMOBILIARIA DE CORTES para probar el change:
-- sin NIF y 1 % de valor residual. Correr despues de alta-macros-bienes-uso.sql.

UPDATE CONFIGURACION_GENERAL SET VALOR_BOOLEANO = 0 WHERE MACRO = 'BUUSANIF';
UPDATE CONFIGURACION_GENERAL SET VALOR_NUMERICO = 1 WHERE MACRO = 'BUPORCRES';

-- Restaurar al terminar las pruebas (estado de DESARROLLO):
-- UPDATE CONFIGURACION_GENERAL SET VALOR_BOOLEANO = 1 WHERE MACRO = 'BUUSANIF';
-- UPDATE CONFIGURACION_GENERAL SET VALOR_NUMERICO = NULL WHERE MACRO = 'BUPORCRES';
