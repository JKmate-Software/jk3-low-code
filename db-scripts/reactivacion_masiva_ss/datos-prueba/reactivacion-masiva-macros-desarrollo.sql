-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCION
-- Base destino: DESARROLLO | Change: openspec/changes/dm-ticket-75335-reactivacion-masiva-solicitudes
-- Limpieza: UPDATE CONFIGURACION_GENERAL SET VALOR_CARACTER = NULL WHERE MACRO = 'ESTREACORI';
--           UPDATE CONFIGURACION_GENERAL SET VALOR_NUMERICO = NULL WHERE MACRO = 'ESTREACDES';
-- Idempotente: reejecutable. Requiere 02-macros-reactivacion.sql aplicado.
-- En DESARROLLO no existen los estados 2008/5000 de Plenitud: se usan 23 (B) y 1014 (PRUEBA), que son los estados
-- de baja con solicitudes en contratos (contratos 2 y 10, verificado el 2026-11-13). Destino: 1 (NORMAL).
-- Casos disponibles con estos valores (2026-11-13):
--   652201 (contrato 2, cedula 734242342): 2 integrantes salieron con la solicitud -> reactivable.
--   643270 (contrato 10, cedula 1054996097): 1 integrante -> reactivable.
--   27905  (contrato 2, cedula 1075012): ningun integrante con la misma fecha -> error "sin integrantes".
-- Para volver a ponerlas en baja despues de probar, usar los valores *_ANT de REACTIVACIONES_SOL_DETALLES e
-- REACTIVACIONES_SOL_INTEGRANTES del lote.

UPDATE CONFIGURACION_GENERAL SET VALOR_CARACTER = '23,1014' WHERE MACRO = 'ESTREACORI';

UPDATE CONFIGURACION_GENERAL SET VALOR_NUMERICO = 1 WHERE MACRO = 'ESTREACDES';
