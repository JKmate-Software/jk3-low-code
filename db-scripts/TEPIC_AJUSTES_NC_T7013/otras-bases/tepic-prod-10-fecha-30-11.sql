-- Change: apt-polizas-ajuste-nc-t7013 (task 5.1). Base: tepic-prod. Con ok del desarrollador; cada sentencia con `change`.
-- Pedido del desarrollador (2026-12-01): los 19 asientos de ajuste T7013 y sus polizas van con fecha 30/11/2026.
-- Destructivo sobre datos existentes (solo fechas). Estado previo y vuelta atras: tepic-prod-10-fecha-30-11-rollback.sql
--   (fecha original = TEPIC_AJUSTES_NC_T7013.FECHA, que NO se modifica: queda como respaldo).
-- Sin triggers de update que actuen sobre fechas (TR_COMPROBANTES_UPD solo completa FECHA_HORA_CARGA si es NULL).

-- 1. Asientos de ajuste (COD_ASIENTO 795969 a 795987)
UPDATE ASIENTOS A
SET A.FECHA = DATE '2026-11-30'
WHERE A.COD_ASIENTO IN (SELECT T.COD_ASIENTO FROM TEPIC_AJUSTES_NC_T7013 T);

-- 2. Comprobantes de las polizas
UPDATE COMPROBANTES C
SET C.FECHA = DATE '2026-11-30', C.FECHA_CONTABLE = DATE '2026-11-30'
WHERE C.COD_TALONARIO = 10707
  AND C.NRO_COMPROBANTE IN ('P-CM00-00000411', 'P-CM00-00000412', 'P-CM00-00000413', 'P-CM00-00000414',
                            'P-CM00-00000415', 'P-CM00-00000416', 'P-CM00-00000417', 'P-CM00-00000418',
                            'P-CM00-00000419', 'P-CM00-00000420', 'P-CM00-00000421', 'P-CM00-00000422',
                            'P-CM00-00000423', 'P-CM00-00000424', 'P-CM00-00000425', 'P-CM00-00000426',
                            'P-CM00-00000427', 'P-CM00-00000428', 'P-CM00-00000429');

-- 3. Movimientos de fondos de las polizas
UPDATE MOVIMIENTOS_FONDOS M
SET M.FECHA = DATE '2026-11-30'
WHERE M.COD_MOVIMIENTO_FONDO IN (729752, 729753, 729754, 729755, 729756, 729757, 729758, 729759, 729760, 729761,
                                 729762, 729763, 729764, 729765, 729766, 729767, 729770, 729771, 729772);
