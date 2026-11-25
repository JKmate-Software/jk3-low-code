-- Change: dreg-preconciliacion-entendible | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- 01 - CUENTAS_FONDOS.DIAS_TOLERANCIA_CONCILIACION (columna nueva)
-- Días de diferencia que admite la conciliación automática entre la fecha del banco y la del
-- sistema para esa cuenta. NULL = 3 (valor por defecto; lo resuelven los SP con COALESCE).
-- Base destino: DESARROLLO. No modifica filas existentes.
-- Inverso: ALTER TABLE CUENTAS_FONDOS DROP DIAS_TOLERANCIA_CONCILIACION;

ALTER TABLE CUENTAS_FONDOS ADD DIAS_TOLERANCIA_CONCILIACION SMALLINT DEFAULT 3;
