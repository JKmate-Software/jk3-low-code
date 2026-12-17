-- Change: ba-notificaciones-escritorio-portal-tickets | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Rollback: columna nueva, no lleva archivo aparte (ver db-scripts/README.md) -- para revertir:
--   ALTER TABLE USUARIOS DROP HABILITA_NOTIF_ESCRITORIO;
--
-- Motivo: preferencia por usuario para notificaciones de escritorio nativas en "Portal de Tickets"
-- (ver openspec/changes/ba-notificaciones-escritorio-portal-tickets/proposal.md). Mismo patrón que
-- USUARIOS.PERMITE_FACTURAR / PUEDE_PRESUPUESTAR, ya existentes.

ALTER TABLE USUARIOS ADD HABILITA_NOTIF_ESCRITORIO SMALLINT DEFAULT 0;

UPDATE USUARIOS SET HABILITA_NOTIF_ESCRITORIO = 0 WHERE HABILITA_NOTIF_ESCRITORIO IS NULL;
