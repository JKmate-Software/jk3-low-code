-- Change: apt-diot-omitir-articulos | Task: 2.2 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-17
-- Change: apt-diot-omitir-articulos (sin tarea ni ticket)
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador (design.md D1).
-- Que hace: marca los dos articulos de IEPS que no se informan en la DIOT (design.md D3).
--   COMB-0003 COMBUSTIBLES IEPS / IMP-0009 IEPS VARIOS. Afecta 2 filas.
-- Destructivo (UPDATE): respaldo en rollback/tepic-prod-02-articulos_omitir_en_diot_datos-rollback.sql
-- Orden: aplicar DESPUES de 01-articulos_omitir_en_diot.sql.
-- Idempotente.

UPDATE ARTICULOS SET OMITIR_EN_DIOT = 1 WHERE COD_ARTICULO IN ('COMB-0003', 'IMP-0009');
