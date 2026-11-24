-- Change: dm-ticket-69531-pagos-titulares-retirados | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Change: dm-ticket-69531-pagos-titulares-retirados (Ticket JKmate #69531) | Task 1.2
-- TIPOS_VENCIMIENTOS.REACTIVA_AL_DIA: 1 = el titular retirado (estado de ESTREACORI) de un contrato con este tipo
-- de vencimiento vuelve al estado de ESTREACDES cuando queda al dia al cobrar en abm/imputyfacturacion.
-- Nullable con DEFAULT 0: las filas existentes se leen como 0 (PRV_REACTIVAR_CONFIG_AL_DIA usa COALESCE).
-- No es idempotente: si la columna ya existe, el ALTER falla y no hay que reintentarlo.
-- Estado previo: rollback/tipos-vencimientos-reactiva-al-dia-rollback.sql (task 1.1).
-- Inverso (despues de restaurar PROC_PROCESAR_PAGOS_YF y borrar PRV_REACTIVAR_CONFIG_AL_DIA):
--   ALTER TABLE TIPOS_VENCIMIENTOS DROP REACTIVA_AL_DIA;

ALTER TABLE TIPOS_VENCIMIENTOS ADD REACTIVA_AL_DIA SMALLINT DEFAULT 0;

COMMENT ON COLUMN TIPOS_VENCIMIENTOS.REACTIVA_AL_DIA IS 'Reactiva al titular retirado que queda al dia al cobrar en Imputacion y Facturacion (1 = si)';
