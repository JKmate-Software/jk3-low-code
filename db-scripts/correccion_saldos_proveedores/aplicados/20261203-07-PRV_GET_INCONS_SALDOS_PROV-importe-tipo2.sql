-- Change: ap-tarea-7067-correccion-saldos-proveedores | Task: 3.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
-- Modifica PRV_GET_INCONS_SALDOS_PROV (objeto del change): en las filas de tipo 2, PAGADO pasa a ser
-- el MONTO_PAGADO del pago cancelado con el movimiento invalido (la spec pide mostrar ese importe).
-- Las filas de tipo 1 y 3 no cambian. Ningun consumidor usa PAGADO (PRV_REARMAR_CUOTA_PROV y
-- PRV_CORR_SALDO_FAVOR_PROV leen tipo, CORREGIBLE, MOTIVO, proveedor y monto).
-- Respaldo: rollback/07-PRV_GET_INCONS_SALDOS_PROV-importe-tipo2-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_INCONS_SALDOS_PROV (
    P_COD_PROVEEDOR INTEGER,
    P_TIPO SMALLINT,
    P_CLAVE INTEGER
)
RETURNS (
    TIPO_INCONSISTENCIA SMALLINT,
    DESCRIPCION_TIPO VARCHAR(60),
    COD_PROVEEDOR INTEGER,
    RAZON_SOCIAL VARCHAR(100),
    COD_SALDO_FAVOR INTEGER,
    COD_CREDITO_PROVEEDOR INTEGER,
    CUOTA INTEGER,
    PAGO INTEGER,
    NRO_COMPROBANTE VARCHAR(60),
    COD_MOVIMIENTO_FONDO INTEGER,
    COD_MOVIMIENTO_REVERSION INTEGER,
    FECHA DATE,
    MONTO NUMERIC(18,2),
    PAGADO NUMERIC(18,2),
    PENDIENTE_ACTUAL NUMERIC(18,2),
    PENDIENTE_CORRECTO NUMERIC(18,2),
    DIFERENCIA NUMERIC(18,2),
    CORREGIBLE SMALLINT,
    MOTIVO VARCHAR(200)
)
AS
/*
  Nombre: PRV_GET_INCONS_SALDOS_PROV
  Descripcion: Devuelve las inconsistencias de cuenta corriente de proveedores:
               1 = saldo a favor de un movimiento revertido o anulado,
               2 = pago de cuota cancelado con un movimiento revertido o anulado,
               3 = credito cuyo pendiente no cuadra con MONTO - pagado (tolerancia 0,01).
               Marca CORREGIBLE = 0 con MOTIVO cuando la correccion automatica no es segura.
               PAGADO: en tipo 2 es el importe pagado con el movimiento invalido; en tipo 3,
               lo pagado con movimientos validos.
  Precondiciones: P_TIPO NULL lista todo; P_TIPO = 1 con P_CLAVE = COD_SALDO_FAVOR;
                  P_TIPO = 2 o 3 con P_CLAVE = COD_CREDITO_PROVEEDOR (devuelve filas de tipo 2 y 3
                  del credito). P_COD_PROVEEDOR NULL = todos los proveedores.
  Postcondiciones: no modifica datos.
  Ultima modificacion: 2026-12-03 (PAGADO de tipo 2 = importe del pago invalido)
*/
DECLARE VARIABLE V_SALDO NUMERIC(18,2);
DECLARE VARIABLE V_DEV INTEGER;
DECLARE VARIABLE V_CANT_CUOTAS INTEGER;
DECLARE VARIABLE V_CON_RECARGOS INTEGER;
DECLARE VARIABLE V_CANT_INVALIDOS INTEGER;
DECLARE VARIABLE V_PAGADO_VALIDO NUMERIC(18,2);
BEGIN
  /* Tipo 1: saldos a favor de movimientos revertidos o anulados */
  IF (P_TIPO IS NULL OR P_TIPO = 1) THEN
  BEGIN
    FOR
      SELECT SF.COD_SALDO_FAVOR, SF.COD_PROVEEDOR, P.RAZON_SOCIAL, SF.COD_MOVIMIENTO_FONDO,
             MF.COD_MOVIMIENTO_REVERTIDO, SF.FECHA, SF.MONTO, SF.SALDO, SF.COD_MOVIMIENTO_FONDO_DEV
      FROM SALDOS_A_FAVOR_PROV SF
      INNER JOIN MOVIMIENTOS_FONDOS MF ON MF.COD_MOVIMIENTO_FONDO = SF.COD_MOVIMIENTO_FONDO
      INNER JOIN PROVEEDORES P ON P.COD_PROVEEDOR = SF.COD_PROVEEDOR
      WHERE SF.SALDO <> 0
        AND (MF.ANULADO = 1 OR MF.COD_MOVIMIENTO_REVERTIDO IS NOT NULL)
        AND (:P_COD_PROVEEDOR IS NULL OR SF.COD_PROVEEDOR = :P_COD_PROVEEDOR)
        AND (:P_CLAVE IS NULL OR SF.COD_SALDO_FAVOR = :P_CLAVE)
      INTO :COD_SALDO_FAVOR, :COD_PROVEEDOR, :RAZON_SOCIAL, :COD_MOVIMIENTO_FONDO,
           :COD_MOVIMIENTO_REVERSION, :FECHA, :MONTO, :V_SALDO, :V_DEV
    DO
    BEGIN
      TIPO_INCONSISTENCIA = 1;
      DESCRIPCION_TIPO = 'Saldo a favor de pago revertido o anulado';
      COD_CREDITO_PROVEEDOR = NULL;
      CUOTA = NULL;
      PAGO = NULL;
      NRO_COMPROBANTE = NULL;
      PAGADO = NULL;
      PENDIENTE_ACTUAL = V_SALDO;
      PENDIENTE_CORRECTO = 0;
      DIFERENCIA = 0 - V_SALDO;
      CORREGIBLE = 1;
      MOTIVO = NULL;
      IF (V_SALDO <> MONTO OR V_DEV IS NOT NULL) THEN
      BEGIN
        CORREGIBLE = 0;
        MOTIVO = 'El saldo a favor ya fue aplicado o devuelto: revisar a mano.';
      END
      SUSPEND;
    END
  END

  /* Tipos 2 y 3: creditos con pagos de movimientos invalidos o pendiente que no cuadra */
  IF (P_TIPO IS NULL OR P_TIPO IN (2, 3)) THEN
  BEGIN
    FOR
      SELECT X.COD_CREDITO_PROVEEDOR, X.COD_PROVEEDOR, X.RAZON_SOCIAL, X.NRO_COMPROBANTE, X.FECHA,
             X.MONTO, X.CANT_CUOTAS, X.CON_RECARGOS, X.PAGADO, X.PENDIENTE, X.CANT_INVALIDOS
      FROM (
        SELECT CR.COD_CREDITO_PROVEEDOR, CR.COD_PROVEEDOR, P.RAZON_SOCIAL,
               TRIM(CP.NRO_COMPROBANTE) AS NRO_COMPROBANTE, CP.FECHA, CR.MONTO,
               COUNT(DISTINCT CU.CUOTA) AS CANT_CUOTAS,
               SUM(IIF(CU.PUNITORIO <> 0 OR CU.GASTOS <> 0 OR CU.DESCUENTO <> 0, 1, 0)) AS CON_RECARGOS,
               SUM(IIF(CU.ANULADO = 0
                       AND (MF.COD_MOVIMIENTO_FONDO IS NULL
                            OR (MF.ANULADO = 0 AND MF.COD_MOVIMIENTO_REVERTIDO IS NULL)),
                       CU.MONTO_PAGADO, 0)) AS PAGADO,
               SUM(IIF(CU.ANULADO = 0 AND CU.FECHA_PAGO IS NULL, CU.MONTO_CUOTA, 0)) AS PENDIENTE,
               SUM(IIF(CU.ANULADO = 0 AND CU.MONTO_PAGADO > 0
                       AND (MF.ANULADO = 1 OR MF.COD_MOVIMIENTO_REVERTIDO IS NOT NULL), 1, 0)) AS CANT_INVALIDOS
        FROM CREDITOS_PROVEEDORES CR
        INNER JOIN PROVEEDORES P ON P.COD_PROVEEDOR = CR.COD_PROVEEDOR
        INNER JOIN CUOTAS_PROVEEDORES CU ON CU.COD_CREDITO_PROVEEDOR = CR.COD_CREDITO_PROVEEDOR
        LEFT JOIN COMPROBANTES_PROVEEDORES CP ON CP.COD_COMPROBANTE_PROVEEDOR = CR.COD_COMPROBANTE_PROVEEDOR
        LEFT JOIN MOVIMIENTOS_FONDOS MF ON MF.COD_MOVIMIENTO_FONDO = CU.COD_MOVIMIENTO_FONDO
        WHERE CR.ANULADO = 0
          AND (:P_COD_PROVEEDOR IS NULL OR CR.COD_PROVEEDOR = :P_COD_PROVEEDOR)
          AND (:P_CLAVE IS NULL OR CR.COD_CREDITO_PROVEEDOR = :P_CLAVE)
        GROUP BY CR.COD_CREDITO_PROVEEDOR, CR.COD_PROVEEDOR, P.RAZON_SOCIAL, CP.NRO_COMPROBANTE,
                 CP.FECHA, CR.MONTO
      ) X
      WHERE X.CANT_INVALIDOS > 0 OR ABS(X.MONTO - X.PAGADO - X.PENDIENTE) >= 0.01
      INTO :COD_CREDITO_PROVEEDOR, :COD_PROVEEDOR, :RAZON_SOCIAL, :NRO_COMPROBANTE, :FECHA,
           :MONTO, :V_CANT_CUOTAS, :V_CON_RECARGOS, :PAGADO, :PENDIENTE_ACTUAL, :V_CANT_INVALIDOS
    DO
    BEGIN
      COD_SALDO_FAVOR = NULL;
      V_PAGADO_VALIDO = PAGADO;
      PENDIENTE_CORRECTO = MONTO - PAGADO;
      DIFERENCIA = PENDIENTE_CORRECTO - PENDIENTE_ACTUAL;
      CORREGIBLE = 1;
      MOTIVO = NULL;
      IF (V_CANT_CUOTAS > 1) THEN
      BEGIN
        CORREGIBLE = 0;
        MOTIVO = 'El credito tiene mas de una cuota: corregir a mano.';
      END
      ELSE IF (V_CON_RECARGOS > 0) THEN
      BEGIN
        CORREGIBLE = 0;
        MOTIVO = 'El credito tiene punitorio, gastos o descuento: corregir a mano.';
      END
      ELSE IF (PAGADO > MONTO) THEN
      BEGIN
        CORREGIBLE = 0;
        MOTIVO = 'Lo pagado supera el monto del credito: revisar a mano.';
      END

      /* Una fila de tipo 2 por cada pago cancelado con un movimiento invalido; PAGADO es el importe
         pagado con ese movimiento */
      IF (V_CANT_INVALIDOS > 0) THEN
      BEGIN
        TIPO_INCONSISTENCIA = 2;
        DESCRIPCION_TIPO = 'Cuota pagada con movimiento revertido o anulado';
        FOR
          SELECT CU.CUOTA, CU.PAGO, CU.COD_MOVIMIENTO_FONDO, MF.COD_MOVIMIENTO_REVERTIDO, CU.MONTO_PAGADO
          FROM CUOTAS_PROVEEDORES CU
          INNER JOIN MOVIMIENTOS_FONDOS MF ON MF.COD_MOVIMIENTO_FONDO = CU.COD_MOVIMIENTO_FONDO
          WHERE CU.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
            AND CU.ANULADO = 0
            AND CU.MONTO_PAGADO > 0
            AND (MF.ANULADO = 1 OR MF.COD_MOVIMIENTO_REVERTIDO IS NOT NULL)
          ORDER BY CU.CUOTA, CU.PAGO
          INTO :CUOTA, :PAGO, :COD_MOVIMIENTO_FONDO, :COD_MOVIMIENTO_REVERSION, :PAGADO
        DO
          SUSPEND;
      END

      /* Una fila de tipo 3 si el pendiente no cuadra; PAGADO vuelve a lo pagado con movimientos
         validos */
      IF (ABS(DIFERENCIA) >= 0.01) THEN
      BEGIN
        TIPO_INCONSISTENCIA = 3;
        DESCRIPCION_TIPO = 'Cuota pendiente que no cuadra con el credito';
        PAGADO = V_PAGADO_VALIDO;
        CUOTA = NULL;
        PAGO = NULL;
        COD_MOVIMIENTO_FONDO = NULL;
        COD_MOVIMIENTO_REVERSION = NULL;
        SUSPEND;
      END
    END
  END
END^

SET TERM ; ^
