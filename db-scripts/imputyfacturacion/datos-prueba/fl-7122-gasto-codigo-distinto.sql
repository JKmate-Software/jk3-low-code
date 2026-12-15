-- Datos de prueba del change fl-tarea-7122-combo-gasto-moratorio (tarea #7122, ticket #75522), task 4.1. Solo DESARROLLO.
-- 1) Segundo gasto en la categoria 2 (INTERESES MORATORIOS) con un codigo distinto de la categoria (9001), para que el
--    combo de gastos no se autoseleccione y el cobro mande un COD_GASTO <> COD_CAT_GASTO.
-- 2) La categoria 3 (MAYOR VALOR, sin gastos) asociada al perfil de prueba 3, para probar el aviso "no tiene gastos".
-- Limpieza (al terminar las pruebas):
--   DELETE FROM DET_PERFIL_CAT_GASTOS WHERE COD_PERFIL_IMP_FACT = 3 AND COD_CAT_GASTO = 3;
--   DELETE FROM GASTOS WHERE COD_GASTO = 9001;  -- solo si ningun DET_COMPROBANTES_GASTOS lo usa
INSERT INTO GASTOS (COD_GASTO, COD_CAT_GASTO, DESCRIPCION, IMPORTE)
VALUES (9001, 2, 'PUNITORIO PRUEBA 7122', 0);

INSERT INTO DET_PERFIL_CAT_GASTOS (COD_PERFIL_IMP_FACT, COD_CAT_GASTO, POR_DEFECTO)
VALUES (3, 3, 0);

-- 3) Task 4.3 (2026-12-04): el 9001 pasa a la categoria 3, asi cada categoria del perfil 3 tiene un solo gasto
--    y se prueba la autoseleccion. El 9001 ya esta usado en la factura M-0012-00421699 (cobro de la 4.2).
UPDATE GASTOS SET COD_CAT_GASTO = 3 WHERE COD_GASTO = 9001;
