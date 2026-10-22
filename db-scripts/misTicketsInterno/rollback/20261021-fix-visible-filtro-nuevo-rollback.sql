-- Rollback de pendientes/08-fix-visible-filtro-nuevo.sql

UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 0
WHERE COD_ESTADO_RECLAMO = 4;
