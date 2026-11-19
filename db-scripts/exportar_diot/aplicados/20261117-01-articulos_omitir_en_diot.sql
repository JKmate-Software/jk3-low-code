-- Change: apt-diot-omitir-articulos | Task: 2.1 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-17
-- Change: apt-diot-omitir-articulos (sin tarea ni ticket)
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador (design.md D1).
-- Que hace: agrega a ARTICULOS el flag OMITIR_EN_DIOT (dominio T_BOOLEAN_NULL, ya existe en tepic-prod:
--   SMALLINT, CHECK VALUE IS NULL OR VALUE IN (0,1), sin default). NULL/0 = se informa en la DIOT,
--   1 = PROC_EXPORTAR_DIOT omite los renglones de ese articulo.
-- No destructivo (columna nueva, nullable).
-- Inverso: ALTER TABLE ARTICULOS DROP OMITIR_EN_DIOT;
--   (antes, aplicar el rollback de 03: PROC_EXPORTAR_DIOT depende de la columna)

ALTER TABLE ARTICULOS ADD OMITIR_EN_DIOT T_BOOLEAN_NULL;
