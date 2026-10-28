-- Change: flc-estados-accionables-tickets | Task: 4 (fix previo a la migración) | Server: manual | Aplicado: 2026-10-20
-- RESULTADOS_RECLAMOS.COD_RESULTADO_RECLAMO=18 ('A PRESUPUESTAR', dado de alta manualmente por el
-- desarrollador -- no existía en esta base) quedó con COD_ESTADO_RECLAMO=8
-- (PENDIENTE DE CONFIRMACIÓN DEL CLIENTE, EN_TRAMITE=0) en vez de EN TRÁMITE (2), que es el estado
-- bajo el que viven los demás resultados viejos a consolidar (EN TRÁMITE genérico, INICIADO,
-- INICIADO Y EN TRÁMITE). Corrección puntual antes de escribir la migración del grupo 4.
-- No es destructivo sobre datos de negocio (corrige una fila de catálogo recién creada, todavía sin
-- uso) -> no lleva rollback aparte; el UPDATE inverso, por si hace falta deshacerlo:
--   UPDATE RESULTADOS_RECLAMOS SET COD_ESTADO_RECLAMO = 8 WHERE COD_RESULTADO_RECLAMO = 18;

UPDATE RESULTADOS_RECLAMOS
SET COD_ESTADO_RECLAMO = 2
WHERE COD_RESULTADO_RECLAMO = 18
  AND DESCRIPCION = 'A PRESUPUESTAR';
