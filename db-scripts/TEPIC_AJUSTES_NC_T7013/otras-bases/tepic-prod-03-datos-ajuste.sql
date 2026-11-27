-- Tarea 7013 | Change: apt-tarea-7013-asientos-ajuste-nc (design D2)
-- Base: tepic-prod. Con ok del desarrollador sobre el archivo YA GENERADO; cada sentencia con `change`.
--
-- ESTE ARCHIVO SE GENERA EN LA TASK 2.1 desde las consultas A y B de tepic-test-01-calcular-ajuste.sql
-- (base tepic-test). Hasta entonces solo tiene la plantilla. Al generarlo, el agente reemplaza todo lo que
-- sigue a "-- DATOS" y completa este encabezado:
--   Generado: <fecha y hora> desde tepic-test
--   Filas TMP_T7013_AJ_CUENTA: <n> (NCD <n> / NCP <n>)
--   Filas TMP_T7013_AJ_CC:     <n> (NCD <n> / NCP <n>)
--   Ajuste debe por origen:    NCD <importe> (Excel 732.500,08) / NCP <importe> (Excel 237.134,36)
--
-- Formato: DELETE de las dos tablas y despues INSERT ... SELECT ... FROM RDB$DATABASE UNION ALL ...,
-- en bloques de hasta 200 filas por sentencia. Importes con punto decimal y 2 decimales.
-- Inverso: DELETE FROM TMP_T7013_AJ_CC; DELETE FROM TMP_T7013_AJ_CUENTA;

-- DATOS
DELETE FROM TMP_T7013_AJ_CC;
DELETE FROM TMP_T7013_AJ_CUENTA;

-- Ejemplo de bloque (se reemplaza por los datos reales):
-- INSERT INTO TMP_T7013_AJ_CUENTA (ORIGEN, PERIODO, COD_CUENTA, DIF)
--   SELECT 'NCD', 202601, 4104, 60161.00 FROM RDB$DATABASE
--   UNION ALL SELECT 'NCD', 202601, 4751, -12345.67 FROM RDB$DATABASE;
-- INSERT INTO TMP_T7013_AJ_CC (ORIGEN, PERIODO, COD_CUENTA, COD_CENTRO_COSTO, COD_SUCURSAL, DIF)
--   SELECT 'NCD', 202601, 4751, 143, 2010, -12345.67 FROM RDB$DATABASE;
