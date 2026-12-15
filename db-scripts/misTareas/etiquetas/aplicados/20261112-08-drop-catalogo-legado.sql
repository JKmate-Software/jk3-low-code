-- ba-etiquetas-mistareas-catalogo-global
-- Paso 8 (ÚLTIMO) de la migración (Decisión 3/4 de design.md).
--
-- *** APLICAR ESTE SCRIPT SOLO AL FINAL, DESPUÉS de confirmar que 01 a 07 ya están aplicados Y
-- *** que las migraciones de datos (01: catálogo, 03: relación tarea-etiqueta + renombrado de
-- *** duplicados) corrieron correctamente, y que ningún procedure/browser viejo sigue en uso.
--
-- Elimina la columna/FK legada de ASIGNACION_JK3 y los objetos del catálogo viejo
-- (ETIQUETAS_PERSONALES, que arrastra su generador y su FK hacia USUARIOS).
--
-- Orden interno obligatorio: PROC_DEL_ETIQUETA_PERSONAL referencia
-- ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES (UPDATE ... SET COD_ETIQUETAS_PERSONALES = NULL), así
-- que hay que dropear los 3 procedures viejos ANTES del ALTER TABLE/DROP COLUMN -- si no, Firebird
-- rechaza el DROP COLUMN por dependencia (confirmado: error 335544351 "there are 5 dependencies"
-- al intentar correr el ALTER TABLE antes que esto).

DROP PROCEDURE PROC_LIST_ETIQUETAS_PERSONALES;
DROP PROCEDURE PROC_INS_ETIQUETA_PERSONAL;
DROP PROCEDURE PROC_DEL_ETIQUETA_PERSONAL;

ALTER TABLE ASIGNACION_JK3 DROP CONSTRAINT FK_ASIGNACION_JK3_ETIQUETA;
ALTER TABLE ASIGNACION_JK3 DROP COD_ETIQUETAS_PERSONALES;

DROP TABLE ETIQUETAS_PERSONALES;
