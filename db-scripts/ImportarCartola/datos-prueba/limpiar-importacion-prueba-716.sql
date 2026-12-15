-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/dreg-importar-cartola-entendible (tasks 1.3)
-- Limpieza de la importación de prueba en el período 716 (estaba vacío: 0 filas en CARTOLAS_BANCOS y
-- SEMI_CARTOLAS_BANCOS antes de la prueba del 2026-11-18). Idempotente: reejecutable.

DELETE FROM SEMI_CARTOLAS_BANCOS WHERE COD_CONCILIACION_BANCARIA = 716;

DELETE FROM CARTOLAS_BANCOS WHERE COD_CONCILIACION_BANCARIA = 716;