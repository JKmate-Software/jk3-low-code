-- Change: ap-ticket-75218-desimputar-pago-intermedio | Task: 1.2 | Ticket 75218
-- CORRECCION DE DATOS EN BASE DE CLIENTE: Plenitud (produccion). La corre el desarrollador a mano;
-- el agente no la ejecuta en bases de cliente (db-scripts/README.md) y no pasa a aplicados/.
-- Respaldo: rollback/01-corregir-cuotas-prov-plenitud-rollback.sql (16 filas, foto 2026-11-05).
--
-- Reconstruye las cuotas de los creditos 30494, 31300, 36033, 36138, 37229 y 37231 en
-- CUOTAS_PROVEEDORES con esta regla (design.md, D1):
--   - importe original = MONTO_CUOTA del PAGO 1;
--   - los pagos con MONTO_PAGADO > 0 quedan primero, en su orden actual de PAGO, renumerados 1..n,
--     con MONTO_CUOTA = saldo previo y TOTAL = MONTO_CUOTA - MONTO_PAGADO;
--   - queda un unico pago pendiente al final por el saldo (se reutiliza el primer pendiente, que
--     conserva FECHA_VENCIMIENTO/COD_CREDITO_IMPUTACION/OBSERVACIONES); los demas pendientes se borran.
-- Idempotente: reejecutarlo sobre una cuota ya sana la deja igual.
--
-- Resultado esperado:
--   37231: PAGO 1 OP 7.400.334 (MONTO_CUOTA 7.620.000) | PAGO 2 pendiente 219.666
--   37229: PAGO 1 OP 5.797.012 (MONTO_CUOTA 6.022.500) | PAGO 2 pendiente 225.488
--   31300: PAGO 1 OP 474.145 (MONTO_CUOTA 475.000)     | PAGO 2 pendiente 855
--   36138: PAGO 1 Ret 53.581,75 | PAGO 2 Ret 3.858 | PAGO 3 OP 2.493.050,25 | PAGO 4 pendiente 1,00
--   30494: PAGO 1 pendiente 800.000
--   36033: PAGO 1 pendiente 1.950.000
--
-- Verificacion (antes y despues):
--   SELECT C.COD_CREDITO_PROVEEDOR, C.CUOTA, C.PAGO, C.MONTO_CUOTA, C.MONTO_PAGADO, C.TOTAL,
--          C.COD_MOVIMIENTO_FONDO, C.FECHA_PAGO
--   FROM CUOTAS_PROVEEDORES C
--   WHERE C.COD_CREDITO_PROVEEDOR IN (30494, 31300, 36033, 36138, 37229, 37231)
--   ORDER BY 1, 2, 3;

SET TERM ^ ;

EXECUTE BLOCK
AS
DECLARE VARIABLE V_CRED INTEGER;
DECLARE VARIABLE V_CUOTA INTEGER;
DECLARE VARIABLE V_ORIGINAL NUMERIC(18,3);
DECLARE VARIABLE V_SALDO NUMERIC(18,3);
DECLARE VARIABLE V_PEND INTEGER;
DECLARE VARIABLE V_PAGO INTEGER;
DECLARE VARIABLE V_PAGADO NUMERIC(18,3);
DECLARE VARIABLE V_NRO INTEGER;
BEGIN
  FOR
    SELECT C.COD_CREDITO_PROVEEDOR, C.CUOTA, C.MONTO_CUOTA
    FROM CUOTAS_PROVEEDORES C
    WHERE C.COD_CREDITO_PROVEEDOR IN (30494, 31300, 36033, 36138, 37229, 37231)
    AND C.PAGO = 1
    -- el ORDER BY materializa el cursor: no vuelve a leer los PAGO 1 que se renumeran adentro
    ORDER BY C.COD_CREDITO_PROVEEDOR, C.CUOTA
    INTO :V_CRED, :V_CUOTA, :V_ORIGINAL
  DO
  BEGIN
    -- Primer pago pendiente: es el que queda como pendiente final
    V_PEND = NULL;
    SELECT MIN(C.PAGO)
    FROM CUOTAS_PROVEEDORES C
    WHERE C.COD_CREDITO_PROVEEDOR = :V_CRED AND C.CUOTA = :V_CUOTA
    AND COALESCE(C.MONTO_PAGADO, 0) = 0
    INTO :V_PEND;

    -- Borro los demas pendientes
    DELETE FROM CUOTAS_PROVEEDORES C
    WHERE C.COD_CREDITO_PROVEEDOR = :V_CRED AND C.CUOTA = :V_CUOTA
    AND COALESCE(C.MONTO_PAGADO, 0) = 0
    AND C.PAGO <> :V_PEND;

    -- Libero la numeracion: cancelados a PAGO + 1000, pendiente a 2000
    UPDATE CUOTAS_PROVEEDORES C SET C.PAGO = C.PAGO + 1000
    WHERE C.COD_CREDITO_PROVEEDOR = :V_CRED AND C.CUOTA = :V_CUOTA
    AND COALESCE(C.MONTO_PAGADO, 0) > 0;

    UPDATE CUOTAS_PROVEEDORES C SET C.PAGO = 2000
    WHERE C.COD_CREDITO_PROVEEDOR = :V_CRED AND C.CUOTA = :V_CUOTA
    AND C.PAGO = :V_PEND;

    -- Renumero con el saldo acumulado
    V_SALDO = :V_ORIGINAL;
    V_NRO = 1;
    FOR
      SELECT C.PAGO, COALESCE(C.MONTO_PAGADO, 0)
      FROM CUOTAS_PROVEEDORES C
      WHERE C.COD_CREDITO_PROVEEDOR = :V_CRED AND C.CUOTA = :V_CUOTA
      AND C.PAGO >= 1000
      ORDER BY C.PAGO
      INTO :V_PAGO, :V_PAGADO
    DO
    BEGIN
      UPDATE CUOTAS_PROVEEDORES C SET
        C.PAGO = :V_NRO,
        C.MONTO_CUOTA = :V_SALDO,
        C.TOTAL = :V_SALDO - :V_PAGADO
      WHERE C.COD_CREDITO_PROVEEDOR = :V_CRED AND C.CUOTA = :V_CUOTA
      AND C.PAGO = :V_PAGO;

      V_SALDO = :V_SALDO - :V_PAGADO;
      V_NRO = :V_NRO + 1;
    END

    -- Cuota totalmente cancelada: no queda pendiente
    IF (:V_PEND IS NOT NULL AND :V_SALDO <= 0) THEN
      DELETE FROM CUOTAS_PROVEEDORES C
      WHERE C.COD_CREDITO_PROVEEDOR = :V_CRED AND C.CUOTA = :V_CUOTA
      AND C.PAGO = :V_NRO - 1 AND COALESCE(C.MONTO_PAGADO, 0) = 0;
  END
END^

SET TERM ; ^
