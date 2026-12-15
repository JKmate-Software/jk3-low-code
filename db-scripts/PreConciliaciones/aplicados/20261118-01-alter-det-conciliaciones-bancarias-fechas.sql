-- Change: sync-futuro64-conciliacion (sin change de OpenSpec) | Task: 01 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 01 - ALTER TABLE DET_CONCILIACIONES_BANCARIAS: columnas que usa PROC_GRABAR_REL_CARTOLA (11)
-- Origen: sincronizacion de FUTURO64 (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) a pedido del desarrollador, 2026-11-18. Sin change de OpenSpec.
-- Base destino: DESARROLLO (firebird-desarrollo). Ver docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md.
-- Columnas copiadas de FUTURO64 tal cual (dominio T_FECHA, nullable; FECHA_CONCILICIACION con ese nombre).
-- Inverso: ALTER TABLE DET_CONCILIACIONES_BANCARIAS DROP FECHA_CONCILIACION, DROP FECHA_CONCILICIACION, DROP FECHA_CONSIGNACION;

ALTER TABLE DET_CONCILIACIONES_BANCARIAS
  ADD FECHA_CONCILIACION T_FECHA,
  ADD FECHA_CONCILICIACION T_FECHA,
  ADD FECHA_CONSIGNACION T_FECHA;