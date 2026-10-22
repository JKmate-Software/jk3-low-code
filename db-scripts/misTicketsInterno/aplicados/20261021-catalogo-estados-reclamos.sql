-- Change: flc-reordenar-estados-acciones-tickets | Task: 2.2 | Server: manual | Aplicado: 2026-10-21
-- UPDATE sobre filas existentes de ESTADOS_RECLAMOS: renombres + ocultar 3 estados legacy.
-- Rollback (valores originales): rollback/20261021-catalogo-estados-reclamos-rollback.sql
-- NOTA: este script dejó VISIBLE_FILTRO=0 en el código 4 (NUEVO) sin corregir — bug encontrado al
-- verificar contra la base; corregido por 08-fix-visible-filtro-nuevo.sql.

UPDATE ESTADOS_RECLAMOS SET ESTADO = 'NUEVO'
WHERE COD_ESTADO_RECLAMO = 4 AND ESTADO = 'INICIADO';

UPDATE ESTADOS_RECLAMOS SET ESTADO = 'ESPERANDO SU RESPUESTA'
WHERE COD_ESTADO_RECLAMO = 101 AND ESTADO = 'PENDIENTE';

UPDATE ESTADOS_RECLAMOS SET ESTADO = 'RESUELTO'
WHERE COD_ESTADO_RECLAMO = 8 AND ESTADO = 'PENDIENTE DE CONFIRMACIÓN DEL CLIENTE';

UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 0
WHERE COD_ESTADO_RECLAMO IN (6, 7, 5);
