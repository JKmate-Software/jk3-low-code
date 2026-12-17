-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/rg-ticket-75293-administrador-asientos-personal
-- Limpieza: DELETE FROM PERIODOS_CERRADOS WHERE COD_PERIODO_CERRADO = 900001;
--           (incluido en 99-limpieza-fixtures-asientos-personal.sql)
--
-- Solo para el escenario "período cerrado": cierra Personal para la empresa 23 en la fecha contable
-- del período 1073741827 (2012-10-31). Correrlo después de probar generar/eliminar en ese período y
-- borrarlo apenas termina la prueba (bloquea generar y eliminar en ese período).

UPDATE OR INSERT INTO PERIODOS_CERRADOS (COD_PERIODO_CERRADO, MODULO, FECHA_DESDE, FECHA_HASTA, COD_EMPRESA, OBSERVACIONES, COD_USUARIO)
VALUES (900001, 'MOD_PERSON', '2012-10-01', '2012-10-31', 23, 'PRUEBA 75293', 1073741856)
MATCHING (COD_PERIODO_CERRADO);
