-- Change: dm-ticket-74459-plantilla-por-plan-sucursal | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-16
-- Change: dm-ticket-74459-plantilla-por-plan-sucursal | Ticket JKmate #74459
-- Agrega la plantilla de cuota periodica (opcional) a cada par plan + sucursal.
-- NULL = comportamiento actual (el CRM usa la plantilla de la macro CRMPLNTDEF).
-- No es idempotente: si la columna o la FK ya existen, la sentencia falla; revisar a mano.
-- Respaldo previo: db-scripts/plan_servicios_sociales/rollback/plan-serv-soc-sucursales-plantilla-rollback.sql
-- Inverso:
--   ALTER TABLE PLAN_SERV_SOC_SUCURSALES DROP CONSTRAINT FK_PLAN_SERV_SOC_SUC_PLANTILLA;
--   ALTER TABLE PLAN_SERV_SOC_SUCURSALES DROP COD_PLANTILLA_CUOTA_PERIODICA;

ALTER TABLE PLAN_SERV_SOC_SUCURSALES ADD COD_PLANTILLA_CUOTA_PERIODICA INTEGER;

ALTER TABLE PLAN_SERV_SOC_SUCURSALES ADD CONSTRAINT FK_PLAN_SERV_SOC_SUC_PLANTILLA
  FOREIGN KEY (COD_PLANTILLA_CUOTA_PERIODICA)
  REFERENCES PLANTILLAS_CUOTAS_PERIODICAS (COD_PLANTILLA_CUOTA_PERIODICA)
  ON UPDATE CASCADE;
