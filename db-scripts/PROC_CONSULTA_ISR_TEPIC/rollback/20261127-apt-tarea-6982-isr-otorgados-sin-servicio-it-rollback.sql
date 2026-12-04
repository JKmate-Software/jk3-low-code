-- Rollback de: pendientes/apt-tarea-6982-isr-otorgados-sin-servicio-it.sql
-- Change: apt-tarea-6982-isr-otorgados-sin-servicio-it | Task: 1.1
-- Base: tepic-prod (D:\JAKEMATE\BASE\JARDINESTEPIC.FDB), firebird-clientes
-- Estado previo leído el 2026-11-27, antes del UPDATE:
--   SELECT COD_CONTRATO, COD_ESTADO_OTORGAMIENTO FROM CONTRATOS
--    WHERE COD_CONTRATO IN (130855, 130856, 132905, 140713);
--   130855 -> 3 | 130856 -> 3 | 132905 -> 3 | 140713 -> 3   (3 = Otorgado)
-- Triggers de CONTRATOS revisados (task 1.2): ningún trigger de usuario BEFORE/AFTER UPDATE;
-- solo TR_CONTRATOS_2 (BEFORE INSERT) usa COD_ESTADO_OTORGAMIENTO. Los CHECK_* son de sistema (FK).

UPDATE CONTRATOS
   SET COD_ESTADO_OTORGAMIENTO = 3
 WHERE COD_CONTRATO IN (130855, 130856, 132905, 140713)
   AND COD_ESTADO_OTORGAMIENTO = 2;
