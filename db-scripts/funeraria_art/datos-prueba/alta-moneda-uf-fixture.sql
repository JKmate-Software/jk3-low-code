-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: PLENITEST (desarrollo) | Change: openspec/changes/fl-pesificar-articulos-sepelio-uf
-- Limpieza: DELETE FROM DET_MONEDAS WHERE COD_MONEDA = 3; DELETE FROM MONEDAS WHERE COD_MONEDA = 3;
--
-- El cliente real que solicita este change ya tiene UF dada de alta en MONEDAS/DET_MONEDAS en su
-- base (no es un entregable de este change). PLENITEST no tiene ese dato, asi que se crea aca aparte
-- para poder ejercitar la recotizacion (tasks.md 2.1/2.2; design.md Risk de DET_MONEDAS vacia).
-- Idempotente: borra e inserta siempre los mismos valores.

DELETE FROM DET_MONEDAS WHERE COD_MONEDA = 3;
DELETE FROM MONEDAS WHERE COD_MONEDA = 3;

INSERT INTO MONEDAS
  (COD_MONEDA, MONEDA, COTIZACION, SIMBOLO, PIDE_NUMERO_BILLETE, MONEDA_SINGULAR, CANT_DECIMALES, SEPARADOR_MILES, SEPARADOR_DECIMAL)
VALUES
  (3, 'UF', 37000.000, 'UF', 0, 'UF', 2, '.', ',');

-- Vigencia antigua (para poder simular que la cotizacion cambio entre la carga y la facturacion).
INSERT INTO DET_MONEDAS (COD_MONEDA, FECHA_VIG_INICIO, COTIZACION) VALUES (3, '2020-01-01', 35000.000);
-- Vigencia actual.
INSERT INTO DET_MONEDAS (COD_MONEDA, FECHA_VIG_INICIO, COTIZACION) VALUES (3, CURRENT_DATE, 37000.000);
