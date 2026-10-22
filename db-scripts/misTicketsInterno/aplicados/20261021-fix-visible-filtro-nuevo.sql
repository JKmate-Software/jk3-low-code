-- Change: flc-reordenar-estados-acciones-tickets | Task: 2.6 | Server: manual | Aplicado: 2026-10-21
-- 02-catalogo-estados-reclamos.sql renombró INICIADO -> NUEVO (cod 4) pero no corrigió
-- VISIBLE_FILTRO: ese estado venía en 0 (legacy oculto) y la propuesta pide que NUEVO sea visible
-- (VISIBLE_FILTRO=1). Bug encontrado al verificar contra la base tras aplicar los primeros 4
-- scripts — 101 y 8 no tenían este problema (ya estaban en VISIBLE_FILTRO=1).
-- Rollback: rollback/20261021-fix-visible-filtro-nuevo-rollback.sql
-- Verificado contra la base: COD_ESTADO_RECLAMO=4 quedó VISIBLE_FILTRO=1.

UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1
WHERE COD_ESTADO_RECLAMO = 4 AND ESTADO = 'NUEVO';
