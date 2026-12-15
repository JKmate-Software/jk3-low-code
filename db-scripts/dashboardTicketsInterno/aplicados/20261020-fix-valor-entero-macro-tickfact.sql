-- Change: flc-estados-accionables-tickets | Task: 2.4 | Server: manual | Aplicado: 2026-10-20
-- alta-macro-tickfact.sql se corrió OK (COD_CONFIGURACION=178, MACRO='TICKFACT' quedó creado) pero
-- VALOR_ENTERO quedó en NULL en vez de apuntar a RESULTADOS_RECLAMOS.COD_RESULTADO_RECLAMO=15
-- ('A FACTURAR') -- la subquery no resolvió, probablemente por orden/commit al ejecutar los 3
-- scripts. Esta es la corrección puntual (UPDATE, no INSERT) sobre esa misma fila.
-- No es destructivo sobre datos de negocio (corrige una fila de catálogo recién creada, todavía sin
-- uso) -> no lleva rollback aparte; el UPDATE inverso, por si hace falta deshacerlo:
--   UPDATE CONFIGURACION_GENERAL SET VALOR_ENTERO = NULL WHERE MACRO = 'TICKFACT';

UPDATE CONFIGURACION_GENERAL
SET VALOR_ENTERO = (SELECT COD_RESULTADO_RECLAMO FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'A FACTURAR')
WHERE MACRO = 'TICKFACT';
