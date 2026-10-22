-- Change: flc-estados-accionables-tickets | Task: 5.1 (fix post-aplicación de alta-macros-colas-trabajo.sql) | Server: manual | Aplicado: 2026-10-20
-- EST10DIAS (COD_CONFIGURACION=189) quedó con VALOR_ENTERO=NULL: la macro apuntaba a
-- ESTADOS_RECLAMOS buscando 'PRESUPUESTO PENDIENTE APROBACIÓN', pero ese texto es un RESULTADO
-- (RESULTADOS_RECLAMOS.COD_RESULTADO_RECLAMO=8), no un ESTADO -- ESTADOS_RECLAMOS solo tiene
-- 'PRESUPUESTO APROBADO' (6). El estado padre real de ese resultado es el genérico 'PENDIENTE' (101).
-- Corrección puntual (UPDATE, no INSERT) sobre esa misma fila: TABLA_REFERENCIA/CAMPO_REFERENCIA
-- pasan a apuntar a RESULTADOS_RECLAMOS/COD_RESULTADO_RECLAMO, y VALOR_ENTERO se resuelve contra esa
-- tabla.
-- No destructivo sobre datos de negocio (corrige una fila de catálogo recién creada, todavía sin
-- uso) -> no lleva rollback aparte; el UPDATE inverso, por si hace falta deshacerlo:
--   UPDATE CONFIGURACION_GENERAL SET VALOR_ENTERO = NULL, TABLA_REFERENCIA = 'ESTADOS_RECLAMOS',
--     CAMPO_REFERENCIA = 'COD_ESTADO_RECLAMO' WHERE MACRO = 'EST10DIAS';

UPDATE CONFIGURACION_GENERAL
SET TABLA_REFERENCIA = 'RESULTADOS_RECLAMOS',
    CAMPO_REFERENCIA = 'COD_RESULTADO_RECLAMO',
    VALOR_ENTERO = (SELECT COD_RESULTADO_RECLAMO FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'PRESUPUESTO PENDIENTE APROBACIÓN')
WHERE MACRO = 'EST10DIAS';
