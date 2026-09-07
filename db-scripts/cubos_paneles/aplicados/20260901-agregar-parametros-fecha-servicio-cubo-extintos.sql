-- Change: ticket-74124-filtro-fecha-servicio-cubo-extintos
-- Agrega los parametros FECHA_DESDE_SERVICIO / FECHA_HASTA_SERVICIO a PARAMETROS_PANELES para el
-- panel cubo "Extintos" (COD_PANEL = 107), asi el webservice getParametrosPaneles (consumido por el
-- formulario abm/cubos_paneles) los expone en la UI del panel junto a los filtros de fecha de
-- fallecimiento ya existentes. Estos son los parametros nuevos que agrega
-- agregar-filtro-fecha-servicio-cubo-extintos.sql a la firma de CUBO_INHUMADOS_SEV_SEP.
-- COD_PARAMETRO se especifica explicito: en la instancia de DESARROLLO esta tabla tiene un trigger
-- CRE_PARAMETROS_PANELES que lo autogenera via GEN_ID, pero al ejecutar este script en Flores dio
-- "Validation error ... COD_PARAMETRO ... null" -- ese trigger no existe o esta inactivo en esa
-- instancia. Como la PK es compuesta (COD_PARAMETRO, COD_PANEL), alcanza con un valor unico dentro
-- de COD_PANEL = 107; se usan 3 y 4, siguiendo la secuencia ya usada por este panel (confirmada por
-- el desarrollador, 2026-09-01: 1=FECHA_DESDE, 2=FECHA_HASTA -- ningun otro COD_PARAMETRO ocupado
-- para COD_PANEL = 107).
-- ORDEN continua esa misma secuencia: 1=FECHA_DESDE, 2=FECHA_HASTA.

INSERT INTO PARAMETROS_PANELES (COD_PARAMETRO, NOMBRE, DATO, TIPO_DATO, NOMBRE_TABLA_REF, CAMPO_TABLA_REF, ORDEN, COD_PANEL)
VALUES (3, 'FECHA_DESDE_SERVICIO', NULL, 'Fecha', NULL, NULL, 3, 107);

INSERT INTO PARAMETROS_PANELES (COD_PARAMETRO, NOMBRE, DATO, TIPO_DATO, NOMBRE_TABLA_REF, CAMPO_TABLA_REF, ORDEN, COD_PANEL)
VALUES (4, 'FECHA_HASTA_SERVICIO', NULL, 'Fecha', NULL, NULL, 4, 107);
