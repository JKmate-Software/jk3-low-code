-- Rollback de fix-macro-tickinici.sql. Valor original de la macro antes del fix.

UPDATE CONFIGURACION_GENERAL SET VALOR_ENTERO = 3 WHERE MACRO = 'TICKINICI';
