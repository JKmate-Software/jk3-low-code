-- Change: ap-ticket-75218-desimputar-pago-intermedio | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-05
-- Change: ap-ticket-75218-desimputar-pago-intermedio | Task: 2.2 | Ticket 75218
-- Modifica un objeto existente: respaldo en rollback/02-PROC_DESIMPUTAR_CUOTA_PROV-rollback.sql (task 2.1)
-- Misma firma. Cambios (design.md, D3):
--   - Si el pago desimputado no es el ultimo, la cuota se rearma SIEMPRE: si el ultimo pago esta
--     pendiente se borra (como antes); en ambos casos el desimputado pasa al final y se renumera
--     recalculando MONTO_CUOTA. Antes solo se rearmaba cuando el ultimo estaba pendiente.
--   - CUOTAS_PROVEEDORES.TOTAL no se asigna: es COMPUTED BY (MONTO_CUOTA - (MONTO_PAGADO + PUNITORIO
--     + GASTOS - DESCUENTO)) y se recalcula solo al cambiar MONTO_CUOTA. En la SEMI si se asigna.
-- Sin literales acentuados ni caracteres fuera de ISO8859_1.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DESIMPUTAR_CUOTA_PROV (
    COD_CREDITO_PROVEEDOR INTEGER,
    CUOTA INTEGER,
    PAGO INTEGER,
    TRANSACCION INTEGER,
    PCOD_CREDITO_CUOTA INTEGER
)
AS
DECLARE VARIABLE PAGO_AUX INTEGER;
DECLARE VARIABLE MONTO_PAGADO_AUX NUMERIC(18,3);
DECLARE VARIABLE PAGO_NEW INTEGER;
DECLARE VARIABLE MONTO_CUOTA_NEW NUMERIC(18,3);
BEGIN
  /*
  Nombre: PROC_DESIMPUTAR_CUOTA_PROV
  Descripcion: desimputa un pago de una cuota de proveedor y deja la cuota con un unico pago
    pendiente al final por el saldo.
  Precondiciones: las validaciones son responsabilidad de quien llama (PROC_SET_SEMICRECUOPROV_JK3,
    PROC_SET_REVERTIR_MOV_FONDO_JK3). No deberia llamarse directamente desde un WS.
  Postcondiciones: pagos cancelados primero, en su orden; MONTO_CUOTA de cada pago = saldo previo;
    a lo sumo un pago pendiente, el ultimo. Con TRANSACCION, SEMI_CREDITOS_CUOTAS_PROV queda igual.
  Ultima modificacion: 2026-11-05, ticket 75218 (desimputar un pago intermedio con pagos
    posteriores cancelados dejaba el pago en 0 con su MONTO_CUOTA original).
  */

  -- Actualizo la semi y la real
  IF (:TRANSACCION IS NOT NULL) THEN
  BEGIN
    UPDATE SEMI_CREDITOS_CUOTAS_PROV S SET
      S.FECHA_PAGO = NULL,
      S.COD_MOVIMIENTO_FONDO = NULL,
      S.COD_COMPROBANTE_PROVEEDOR = NULL,
      S.NRO_COMPROBANTE = NULL,
      S.COD_TALONARIO = NULL,
      S.CODIGO = NULL,
      S.MONTO_PAGADO = 0,
      S.TOTAL = S.MONTO_CUOTA,
      S.ESTADO = 'PENDIENTE'
    WHERE S.COD_CREDITO_CUOTA = :PCOD_CREDITO_CUOTA
    AND S.TRANSACCION = :TRANSACCION;
  END

  UPDATE CUOTAS_PROVEEDORES C SET
    C.FECHA_PAGO = NULL,
    C.COD_MOVIMIENTO_FONDO = NULL,
    C.COD_COMPROBANTE_PROVEEDOR = NULL,
    C.COD_TALONARIO = NULL,
    C.NRO_COMPROBANTE = NULL,
    C.MONTO_PAGADO = 0
  WHERE C.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
  AND C.CUOTA = :CUOTA
  AND C.PAGO = :PAGO;

  --Busco el ultimo pago, lo hago en la real porque en la semi no existen los saldos
  SELECT MAX(CU.PAGO)
  FROM CUOTAS_PROVEEDORES CU
  WHERE CU.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
  AND CU.CUOTA = :CUOTA
  INTO :PAGO_AUX;

  -- Si el desimputado es el ultimo, su MONTO_CUOTA ya es el saldo previo: no hay que rearmar
  IF (:PAGO_AUX <> :PAGO) THEN
  BEGIN
    IF (EXISTS(SELECT 1 FROM CUOTAS_PROVEEDORES CU
      WHERE CU.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
      AND CU.CUOTA = :CUOTA AND CU.PAGO = :PAGO_AUX
      AND CU.MONTO_PAGADO = 0)) THEN
    BEGIN
      -- El ultimo pago esta pendiente, entonces lo borro, para mantener el PCOD_CREDITO_CUOTA ingresado
      -- En teoria, en la SEMI no esta, pero replico las acciones por las dudas
      IF (:TRANSACCION IS NOT NULL) THEN
      BEGIN
        DELETE FROM SEMI_CREDITOS_CUOTAS_PROV S
        WHERE S.TRANSACCION = :TRANSACCION
        AND S.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
        AND S.CUOTA = :CUOTA AND S.PAGO = :PAGO_AUX;
      END

      DELETE FROM CUOTAS_PROVEEDORES C
      WHERE C.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
      AND C.CUOTA = :CUOTA
      AND C.PAGO = :PAGO_AUX;
    END
    -- ticket 75218: si el ultimo pago esta cancelado no se borra nada, pero igual se rearma la cuota

    SELECT C.MONTO_CUOTA
    FROM CUOTAS_PROVEEDORES C
    WHERE C.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
    AND C.CUOTA = :CUOTA AND C.PAGO = 1
    INTO :MONTO_CUOTA_NEW;

    -- Paso la cuota desimputada al final
    IF (:TRANSACCION IS NOT NULL) THEN
    BEGIN
      UPDATE SEMI_CREDITOS_CUOTAS_PROV S SET
        S.PAGO = :PAGO_AUX + 1
      WHERE S.COD_CREDITO_CUOTA = :PCOD_CREDITO_CUOTA
      AND S.TRANSACCION = :TRANSACCION;
    END

    UPDATE CUOTAS_PROVEEDORES C SET
      C.PAGO = :PAGO_AUX + 1
    WHERE C.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
    AND C.CUOTA = :CUOTA
    AND C.PAGO = :PAGO;

    -- Reordeno los pagos
    PAGO_NEW = 1;
    FOR
      SELECT CU.PAGO, CU.MONTO_PAGADO
      FROM CUOTAS_PROVEEDORES CU
      WHERE CU.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
      AND CU.CUOTA = :CUOTA
      ORDER BY CU.COD_CREDITO_PROVEEDOR, CU.CUOTA, CU.PAGO
      INTO :PAGO_AUX, :MONTO_PAGADO_AUX
    DO
    BEGIN
      IF (:TRANSACCION IS NOT NULL) THEN
      BEGIN
        UPDATE SEMI_CREDITOS_CUOTAS_PROV S SET
          S.PAGO = :PAGO_NEW,
          S.MONTO_CUOTA = :MONTO_CUOTA_NEW,
          S.TOTAL = :MONTO_CUOTA_NEW - S.MONTO_PAGADO
        WHERE S.TRANSACCION = :TRANSACCION AND S.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
        AND S.CUOTA = :CUOTA AND S.PAGO = :PAGO_AUX;
      END

      UPDATE CUOTAS_PROVEEDORES C SET
        C.PAGO = :PAGO_NEW,
        C.MONTO_CUOTA = :MONTO_CUOTA_NEW
      WHERE C.COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
      AND C.CUOTA = :CUOTA AND C.PAGO = :PAGO_AUX;

      PAGO_NEW = :PAGO_NEW + 1;
      MONTO_CUOTA_NEW = :MONTO_CUOTA_NEW - COALESCE(:MONTO_PAGADO_AUX, 0);
    END
  END
END^

SET TERM ; ^
