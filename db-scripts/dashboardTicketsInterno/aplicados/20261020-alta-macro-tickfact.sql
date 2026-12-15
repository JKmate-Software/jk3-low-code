-- Change: flc-estados-accionables-tickets | Task: 2.3 | Server: manual | Aplicado: 2026-10-20
-- Alta de macro de configuración general para el resultado de cierre "a facturar", análoga a
-- TICKCIERRE (COD_CONFIGURACION 164, resultado 102 CERRADO) y CATMENTICK (160).
-- Nombre de macro: CONFIGURACION_GENERAL.MACRO es VARCHAR(10) -- 'TICKCIERREFACT' (14 caracteres,
-- el nombre que traía el proposal/design originales) NO entra. Se usa 'TICKFACT' (8 caracteres,
-- mismo prefijo TICK que TICKCIERRE) -- confirmado al escribir este script (quedaba como pregunta
-- abierta en design.md).
-- COD_CONFIGURACION se deja NULL: CRE_CONFIGURACION_GENERAL (BEFORE INSERT) lo asigna via
-- GEN_ID(GEN_CONFIGURACION_GENERAL, 1).
-- El VALOR_ENTERO (COD_RESULTADO_RECLAMO de 'A FACTURAR') se resuelve por subquery -- no se
-- hardcodea el código generado en alta-resultados-colas-de-trabajo.sql, para que este script sirva
-- igual al replicarlo en producción.
-- Debe correr después de alta-resultados-colas-de-trabajo.sql.
-- NOTA: al correrlo en DESARROLLO, VALOR_ENTERO quedó en NULL (ver fix-valor-entero-macro-tickfact.sql,
-- aplicado a continuación) -- probable tema de orden/commit entre statements; si se replica en
-- producción, confirmar VALOR_ENTERO después de correr este script antes de dar la tarea por cerrada.
-- No es destructivo (INSERT de catálogo nuevo) -> no lleva rollback aparte; el DELETE inverso:
--   DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'TICKFACT';

INSERT INTO CONFIGURACION_GENERAL
  (COD_CONFIGURACION, MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_CARACTER, VALOR_FECHA, VALOR_BOOLEANO, TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO, VALOR_ENTERO, VALOR_NUMERICO, VALOR_HORA)
VALUES
  (NULL, 'MOD_CENTRA', 'Resultado cierre ticket portal a facturar', NULL, 'Entero', NULL, NULL, 0, 'RESULTADOS_RECLAMOS', 'COD_RESULTADO_RECLAMO', 'DESCRIPCION', 'TICKFACT',
   (SELECT COD_RESULTADO_RECLAMO FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'A FACTURAR'), NULL, NULL);
