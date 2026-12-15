-- Change: apt-polizas-ajuste-nc-t7013 (design D5). Base: tepic-prod. Con ok del desarrollador; con `change`.
-- Borra las polizas P-CM00 creadas para los asientos de TEPIC_AJUSTES_NC_T7013. No toca los asientos.
-- Para revertir una sola poliza, reemplazar el filtro del SELECT de traza por ese COD_ASIENTO.
-- Orden obligatorio (FK): imputaciones (RESTRICT) -> movimiento (detalle en cascada) -> det. comprobante -> comprobante.

-- 0. Ver que se va a borrar (anotar NRO_COMPROBANTE para los pasos 3 y 4).
SELECT M.COD_MOVIMIENTO_FONDO, M.NRO_COMPROBANTE, M.COD_ASIENTO_CONTABLE
FROM MOVIMIENTOS_FONDOS M
JOIN TEPIC_AJUSTES_NC_T7013 T ON T.COD_ASIENTO = M.COD_ASIENTO_CONTABLE
WHERE M.COD_TALONARIO = 10707;

-- 1. Imputaciones
DELETE FROM IMPUTACIONES_DET_FONDOS I
WHERE I.COD_MOVIMIENTO_FONDO IN (SELECT M.COD_MOVIMIENTO_FONDO FROM MOVIMIENTOS_FONDOS M
                                 JOIN TEPIC_AJUSTES_NC_T7013 T ON T.COD_ASIENTO = M.COD_ASIENTO_CONTABLE
                                 WHERE M.COD_TALONARIO = 10707);

-- 2. Movimientos (DET_MOVIMIENTOS_FONDOS se borra en cascada)
DELETE FROM MOVIMIENTOS_FONDOS M
WHERE M.COD_TALONARIO = 10707
  AND M.COD_ASIENTO_CONTABLE IN (SELECT T.COD_ASIENTO FROM TEPIC_AJUSTES_NC_T7013 T);

-- 3 y 4. Comprobantes: con la lista literal de NRO_COMPROBANTE del paso 0 (ya no hay vinculo para filtrar).
-- DELETE FROM DET_COMPROBANTES D WHERE D.COD_TALONARIO = 10707 AND D.NRO_COMPROBANTE IN ('P-CM00-00000411', ...);
-- DELETE FROM COMPROBANTES C     WHERE C.COD_TALONARIO = 10707 AND C.NRO_COMPROBANTE IN ('P-CM00-00000411', ...);

-- 5. Generador: solo si despues del borrado el maximo volvio al valor previo (410). Si no, se dejan huecos y se avisa.
-- SELECT MAX(NRO_ENTERO_COMP) FROM COMPROBANTES WHERE COD_TALONARIO = 10707;
-- ALTER SEQUENCE GEN_TALONARIO_10707 RESTART WITH 410;
