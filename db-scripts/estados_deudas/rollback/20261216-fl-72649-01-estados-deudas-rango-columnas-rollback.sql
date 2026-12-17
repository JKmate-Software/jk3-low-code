-- Rollback de pendientes/fl-72649-01-estados-deudas-rango-columnas.sql
-- Change: fl-ticket-72649-estados-deuda-por-dias
-- Estado previo: ESTADOS_DEUDAS sin las columnas DIAS_VENCIDOS_DESDE / DIAS_VENCIDOS_HASTA
-- (verificado en DESARROLLO el 2026-12-16 con RDB$RELATION_FIELDS; revalidar en la task 1.1).
-- Antes de correrlo: borrar el trigger ESTADOS_DEUDAS_BIU_RANGO y los SP
-- PRV_ACT_EST_DEU_CONFIG_DIAS / PROC_ACT_EST_DEU_X_DIAS, que dependen de estas columnas,
-- y quitar los controles del ABM abm/estados_deudas ligados a ellas.

ALTER TABLE ESTADOS_DEUDAS DROP DIAS_VENCIDOS_HASTA;

ALTER TABLE ESTADOS_DEUDAS DROP DIAS_VENCIDOS_DESDE;
