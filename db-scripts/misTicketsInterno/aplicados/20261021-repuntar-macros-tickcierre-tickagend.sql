-- Change: flc-reordenar-estados-acciones-tickets | Task: 2.4 | Server: manual | Aplicado: 2026-10-21
-- TICKCIERRE y TICKAGEND alimentan automáticamente resultados que pasan a ACTIVO=0 en este change
-- (CERRADO y AGENDADO respectivamente) — se repuntan a su equivalente activo. Resuelto por subquery
-- contra DESCRIPCION, no se hardcodea el código (puede variar si se re-aplica en otra base).
-- Rollback: rollback/20261021-repuntar-macros-tickcierre-tickagend-rollback.sql
-- Verificado contra la base: TICKCIERRE=5, TICKAGEND=14.

UPDATE CONFIGURACION_GENERAL
SET VALOR_ENTERO = (SELECT COD_RESULTADO_RECLAMO FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'FINALIZADO OK' AND COD_ESTADO_RECLAMO = 3)
WHERE MACRO = 'TICKCIERRE';

UPDATE CONFIGURACION_GENERAL
SET VALOR_ENTERO = (SELECT COD_RESULTADO_RECLAMO FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'EN GESTIÓN' AND COD_ESTADO_RECLAMO = 2)
WHERE MACRO = 'TICKAGEND';
