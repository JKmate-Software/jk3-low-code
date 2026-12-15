-- Change: flcd-asociar-factura-ticket-interno | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-23
-- Rollback: columna nueva, no lleva archivo aparte (ver db-scripts/README.md) -- para revertir:
--   ALTER TABLE USUARIOS DROP PERMITE_FACTURAR;
--
-- Motivo: gate de permiso para el botón "Asociar Factura" de detalleTicketInterno (ver
-- openspec/changes/flcd-asociar-factura-ticket-interno/proposal.md). Mismo patrón que
-- USUARIOS.PUEDE_PRESUPUESTAR, ya existente, usado por PROC_GET_USUARIOS_PRESUPUESTAN.

ALTER TABLE USUARIOS ADD PERMITE_FACTURAR SMALLINT DEFAULT 0;

UPDATE USUARIOS SET PERMITE_FACTURAR = 0 WHERE PERMITE_FACTURAR IS NULL;
