-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/rg-ticket-74734-baja-contratos-honduras
-- Limpieza: DELETE FROM TABLA_PRECOMPILADORES WHERE PRECOMPILADOR = 'PRJ_HONDURAS';
--   (correrla apenas termina la prueba: mientras exista, todos los formularios de DESARROLLO
--   con ramas PRJ_HONDURAS se comportan como Honduras)
-- Idempotente: reejecutable.

UPDATE OR INSERT INTO TABLA_PRECOMPILADORES (PRECOMPILADOR)
VALUES ('PRJ_HONDURAS')
MATCHING (PRECOMPILADOR);
