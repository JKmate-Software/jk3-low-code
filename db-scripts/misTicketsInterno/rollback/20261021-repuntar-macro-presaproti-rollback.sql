-- Rollback de pendientes/10-repuntar-macro-presaproti.sql
-- Valor real relevado el 2026-10-21: PRESAPROTI=6 (PRESUPUESTO APROBADO)

UPDATE CONFIGURACION_GENERAL SET VALOR_ENTERO = 6 WHERE MACRO = 'PRESAPROTI';
