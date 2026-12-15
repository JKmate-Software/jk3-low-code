-- Rollback: revierte el ALTER TABLE que agrega ACCION_NUEVA a NOTIF_MENSAJE_TICKET
-- (change ba-notif-asignado-cambio-estado-accion-ticket). Extraido vía extract_ddl
-- (MCP jk3-CREAR) el 2026-12-15: la tabla antes del cambio no tiene esta columna.

ALTER TABLE NOTIF_MENSAJE_TICKET DROP ACCION_NUEVA;
