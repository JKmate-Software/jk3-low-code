-- Change: flcd-corregir-estados-hardcodeados-mis-tickets-interno | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-26
-- Rollback: db-scripts/mis_tickets/rollback/20261026-orden-filtro-nuevo-rollback.sql
-- ESTADOS_RECLAMOS.ORDEN_FILTRO de NUEVO (COD_ESTADO_RECLAMO = 4) está en NULL -- se fija en 0 para
-- que aparezca primero en la fila de badges de filtro de abm/misTickets (antes de EN TRÁMITE = 1).

UPDATE ESTADOS_RECLAMOS
SET ORDEN_FILTRO = 0
WHERE COD_ESTADO_RECLAMO = 4;
