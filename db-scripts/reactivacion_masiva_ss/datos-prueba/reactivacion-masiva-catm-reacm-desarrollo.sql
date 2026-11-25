-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCION
-- Base destino: DESARROLLO | Change: openspec/changes/dm-ticket-75335-reactivacion-contacto
-- Configura CATM_REACM con una categoria existente en DESARROLLO (la 2177 de Plenitud no existe aca):
-- 148 "Recupero de Ventas" (verificado el 2026-11-19).
-- Limpieza: UPDATE CONFIGURACION_GENERAL SET VALOR_ENTERO = NULL WHERE MACRO = 'CATM_REACM';
-- Idempotente: reejecutable. Requiere pendientes/14-macro-catm-reacm.sql aplicado.
-- Contactos que deja la prueba (DESARROLLO no tiene TR_MENSAJES_CLIENTES_BI, se pueden borrar):
--   DELETE FROM MENSAJES_CLIENTES WHERE COD_CONFIGURACION = 652201
--     AND MENSAJE STARTING WITH 'SOLICITUD REACTIVADA DESDE REACTIVACION MASIVA - Lote <n> ';

UPDATE CONFIGURACION_GENERAL SET VALOR_ENTERO = 148 WHERE MACRO = 'CATM_REACM';
