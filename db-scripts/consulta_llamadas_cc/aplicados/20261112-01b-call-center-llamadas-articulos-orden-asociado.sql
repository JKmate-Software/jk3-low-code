-- Change: dm-ticket-73413-baja-solicitud-sin-integrantes | Task: 2.9 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-12
-- Nivelación con plenitud-test: PROC_LLAMADA_A_SERVICIO_SEP (versión Plenitud) lee CCLA.ORDEN_ASOCIADO, que no existe en
-- DESARROLLO (el CREATE OR ALTER del 07 falló con "Column unknown, CCLA.ORDEN_ASOCIADO" el 2026-11-12).
-- Tipo tomado de plenitud-test: INTEGER, nullable, sin default (dominio anónimo).
-- En DESARROLLO ningún formulario la carga todavía: queda NULL y el artículo se graba sin orden asociado, como hoy.
-- NO idempotente: aplicar una sola vez.
-- Inverso (solo después de restaurar PROC_LLAMADA_A_SERVICIO_SEP desde rollback/):
--   ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS DROP ORDEN_ASOCIADO;

ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS ADD ORDEN_ASOCIADO INTEGER;
