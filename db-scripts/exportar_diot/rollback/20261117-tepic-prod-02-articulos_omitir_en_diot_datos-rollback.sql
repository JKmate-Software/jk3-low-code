-- Rollback de: 02-articulos_omitir_en_diot_datos.sql | Change: apt-diot-omitir-articulos | Task: 1.3
-- Estado previo: OMITIR_EN_DIOT es una columna nueva (script 01), asi que antes del UPDATE vale NULL en todas las filas.

UPDATE ARTICULOS SET OMITIR_EN_DIOT = NULL WHERE COD_ARTICULO IN ('COMB-0003', 'IMP-0009');
