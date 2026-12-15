-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCION
-- Base destino: DESARROLLO | Change: openspec/changes/fl-ticket-75734-representantes-vigentes
-- Limpieza: UPDATE VENDEDOR SET FECHA_BAJA_ACTIVIDAD = NULL WHERE COD_VENDEDOR = 10945;
--   (estado previo verificado el 2026-12-14: FECHA_BAJA_ACTIVIDAD NULL, COD_ESTADO 1)
-- Idempotente: reejecutable. Correr un caso por vez y la limpieza al terminar.
--
-- Vendedores de funeraria en DESARROLLO: 6574 VENDEDOR (39 llamadas) y 10945 FRANCO LEHMANN (13 llamadas).

-- Caso A: baja vencida (ayer) -> 10945 NO debe aparecer en PROC_GET_VENDEDORES_FUN
UPDATE VENDEDOR SET FECHA_BAJA_ACTIVIDAD = CURRENT_DATE - 1 WHERE COD_VENDEDOR = 10945;

-- Caso B: baja programada (dentro de 30 dias) -> 10945 SI debe aparecer
-- UPDATE VENDEDOR SET FECHA_BAJA_ACTIVIDAD = CURRENT_DATE + 30 WHERE COD_VENDEDOR = 10945;

-- Limpieza
-- UPDATE VENDEDOR SET FECHA_BAJA_ACTIVIDAD = NULL WHERE COD_VENDEDOR = 10945;
