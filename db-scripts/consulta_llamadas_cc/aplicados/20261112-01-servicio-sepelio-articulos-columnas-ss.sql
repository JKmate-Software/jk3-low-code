-- Change: dm-ticket-73413-baja-solicitud-sin-integrantes | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-12
-- Nivelación con plenitud-test: columnas que escribe PROC_INGRESO_ARTS_SERVICIO_SEP (versión Plenitud).
-- Tipos tomados de plenitud-test (dominio T_CLAVE_UNICA, nullable).
-- NO idempotente: aplicar una sola vez.
-- Inverso (solo después de restaurar PROC_INGRESO_ARTS_SERVICIO_SEP desde rollback/):
--   ALTER TABLE SERVICIO_SEPELIO_ARTICULOS DROP COD_CONFIGURACION;
--   ALTER TABLE SERVICIO_SEPELIO_ARTICULOS DROP COD_CLIENTE_SS;
--   ALTER TABLE SERVICIO_SEPELIO_ARTICULOS DROP ORDEN_SS;

ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COD_CONFIGURACION T_CLAVE_UNICA;

ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COD_CLIENTE_SS T_CLAVE_UNICA;

ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD ORDEN_SS T_CLAVE_UNICA;
