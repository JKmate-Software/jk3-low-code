-- Change: flc-reordenar-estados-acciones-tickets | Task: 2.1 | Server: manual | Aplicado: 2026-10-21
-- Rollback inverso (no destructivo, ver db-scripts/README.md "Un CREATE nuevo... no llevan archivo
-- aparte"): ALTER TABLE RESULTADOS_RECLAMOS DROP ACTIVO;

ALTER TABLE RESULTADOS_RECLAMOS ADD ACTIVO SMALLINT DEFAULT 1;
