-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/dm-sac-notif-email-cierre-gestion
-- Limpieza: UPDATE RESULTADOS_RECLAMOS SET CERRADO = NULL WHERE COD_RESULTADO_RECLAMO = 1073741838;
--
-- Marca el estado de prueba "PRUEBA" (1073741838, CERRADO hoy en NULL) como estado que cierra la
-- gestion, para probar el encolado de CIERREGESTIONSAC desde la solapa "Actualizar Gestion" del SAC.
-- En DESARROLLO ningun estado tiene CERRADO = 1. Se usa un estado de prueba para no cambiar el
-- comportamiento de estados reales. Idempotente: reejecutable.

UPDATE RESULTADOS_RECLAMOS
SET CERRADO = 1
WHERE COD_RESULTADO_RECLAMO = 1073741838;
