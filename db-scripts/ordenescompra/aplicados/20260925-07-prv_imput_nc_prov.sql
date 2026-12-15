-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.7 | Server: manual | Aplicado: 2026-09-25
-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.7
-- Requiere 01-semi_imputaciones_nc_prov.sql y 05-prv_imputar_cuota_prov.sql. Ver design.md D7.
-- Sin WHEN ... DO y sin excepcion propia: la validacion corre antes de escribir (PRV_VAL_*) y la
-- aplicacion (PRV_APLICAR_*) confia en ella (diseno por contrato). Un error del motor durante la
-- aplicacion sube igual y revierte la transaccion del webservice.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_VAL_IMPUT_NC_PROV (
    P_COD_COMPROBANTE_PROV INTEGER
)
RETURNS (
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PRV_VAL_IMPUT_NC_PROV
  Descripcion: Revalida, antes de grabar la NC, la seleccion de su lote de imputacion: suma de montos
    seleccionados <= TOTAL de la NC, cada monto > 0 y <= SALDO de su factura, y que cada cuota del
    lote (SEMI_CREDITOS_CUOTAS_PROV con TRANSACCION = FILTRO_IMPUTACION) de las facturas
    seleccionadas siga pendiente en CUOTAS_PROVEEDORES con el mismo MONTO_CUOTA (protege contra
    pagos concurrentes). MENSAJE_ERROR nulo = ok; si no, identifica la factura.
  Precondiciones: la NC existe en SEMI_COMPROBANTES_PROVEEDORES (la invoca
    PROC_GUARDAR_SEMI_COMPPROVEEDOR antes de insertar nada).
  Postcondiciones: no escribe nada.
  Ultima modificacion: 2026-09-25 - ap-ticket-73367-imputar-nc-multiples-facturas (alta)
*/
DECLARE VARIABLE V_FILTRO INTEGER;
DECLARE VARIABLE V_TOTAL_NC DECIMAL(18,3);
DECLARE VARIABLE V_SUMA DECIMAL(18,3);
DECLARE VARIABLE V_COD_FACTURA INTEGER;
DECLARE VARIABLE V_NRO_COMPROBANTE CHAR(15);
DECLARE VARIABLE V_SALDO DECIMAL(18,3);
DECLARE VARIABLE V_MONTO DECIMAL(18,3);
BEGIN
  MENSAJE_ERROR = NULL;

  SELECT S.FILTRO_IMPUTACION, S.TOTAL
  FROM SEMI_COMPROBANTES_PROVEEDORES S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROV
  INTO :V_FILTRO, :V_TOTAL_NC;

  IF (:V_FILTRO IS NULL) THEN
  BEGIN
    SUSPEND;
    EXIT;
  END

  SELECT COALESCE(SUM(I.MONTO), 0)
  FROM SEMI_IMPUTACIONES_NC_PROV I
  WHERE I.FILTRO = :V_FILTRO
  AND I.SELECCIONADO = 1
  INTO :V_SUMA;

  IF (:V_SUMA > COALESCE(:V_TOTAL_NC, 0)) THEN
  BEGIN
    MENSAJE_ERROR = 'La suma de los importes a imputar supera el total de la nota de credito';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT I.COD_COMPROBANTE_FACTURA, I.NRO_COMPROBANTE, I.SALDO, I.MONTO
    FROM SEMI_IMPUTACIONES_NC_PROV I
    WHERE I.FILTRO = :V_FILTRO
    AND I.SELECCIONADO = 1
    INTO :V_COD_FACTURA, :V_NRO_COMPROBANTE, :V_SALDO, :V_MONTO
  DO
  BEGIN
    IF (:V_MONTO <= 0 OR :V_MONTO > :V_SALDO) THEN
    BEGIN
      MENSAJE_ERROR = 'El importe a imputar a la factura ' || TRIM(:V_NRO_COMPROBANTE) ||
        ' no es valido (debe ser mayor a 0 y no superar su saldo)';
      LEAVE;
    END

    IF (EXISTS (
      SELECT 1
      FROM SEMI_CREDITOS_CUOTAS_PROV S
      WHERE S.TRANSACCION = :V_FILTRO
      AND S.CRED_COD_COMPROBANTE_PROVEE = :V_COD_FACTURA
      AND NOT EXISTS (
        SELECT 1
        FROM CUOTAS_PROVEEDORES C
        WHERE C.COD_CREDITO_PROVEEDOR = S.COD_CREDITO_PROVEEDOR
        AND C.CUOTA = S.CUOTA
        AND C.PAGO = S.PAGO
        AND C.FECHA_PAGO IS NULL
        AND C.ANULADO = 0
        AND C.MONTO_CUOTA = S.MONTO_CUOTA))) THEN
    BEGIN
      MENSAJE_ERROR = 'La factura ' || TRIM(:V_NRO_COMPROBANTE) ||
        ' tuvo pagos o imputaciones desde que se abrio la imputacion. Vuelva a grabar para recargar las facturas';
      LEAVE;
    END
  END

  SUSPEND;
END^


CREATE OR ALTER PROCEDURE PRV_APLICAR_IMPUT_NC_PROV (
    P_COD_COMPROBANTE_PROV INTEGER
)
AS
/*
  Nombre: PRV_APLICAR_IMPUT_NC_PROV
  Descripcion: Aplica las imputaciones del lote de la NC. Por cada factura seleccionada reparte su
    monto entre sus cuotas pendientes del lote en orden CUOTA, PAGO (de la mas vieja a la mas nueva)
    con PRV_IMPUTAR_CUOTA_PROV (la misma logica de imputacion que PROC_SET_SEMICRECUOPROV_JK3,
    sin tocar SEMI_CREDITOS_CUOTAS_PROV). Despues recalcula SALDOS_A_FAVOR_PROV.SALDO de la NC con
    la misma formula que PROC_SET_SEMICRECUOPROV_JK3 (TOTAL - SUM(MONTO_PAGADO) de las cuotas
    imputadas con la NC) y borra el lote de SEMI_IMPUTACIONES_NC_PROV.
  Precondiciones: PRV_VAL_IMPUT_NC_PROV devolvio MENSAJE_ERROR nulo en la misma transaccion; la NC
    ya existe en COMPROBANTES_PROVEEDORES y su fila en SALDOS_A_FAVOR_PROV ya fue insertada.
  Postcondiciones: cuotas imputadas en CUOTAS_PROVEEDORES con COD_COMPROBANTE_PROVEEDOR = la NC (con
    pago nuevo PAGO + 1 por el resto de una cuota cubierta en parte), SALDOS_A_FAVOR_PROV.SALDO de la
    NC = TOTAL - suma imputada, y lote borrado del staging.
  Ultima modificacion: 2026-09-25 - ap-ticket-73367-imputar-nc-multiples-facturas (alta)
*/
DECLARE VARIABLE V_FILTRO INTEGER;
DECLARE VARIABLE V_FECHA DATE;
DECLARE VARIABLE V_NRO_COMPROBANTE VARCHAR(15);
DECLARE VARIABLE V_CODIGO VARCHAR(10);
DECLARE VARIABLE V_TOTAL_NC NUMERIC(13,3);
DECLARE VARIABLE V_COD_FACTURA INTEGER;
DECLARE VARIABLE V_RESTANTE DECIMAL(18,3);
DECLARE VARIABLE V_COD_CREDITO_CUOTA INTEGER;
DECLARE VARIABLE V_COD_CREDITO_PROVEEDOR INTEGER;
DECLARE VARIABLE V_CUOTA INTEGER;
DECLARE VARIABLE V_PAGO INTEGER;
DECLARE VARIABLE V_MONTO_CUOTA DECIMAL(18,3);
DECLARE VARIABLE V_A_IMPUTAR DECIMAL(18,3);
BEGIN
  SELECT S.FILTRO_IMPUTACION
  FROM SEMI_COMPROBANTES_PROVEEDORES S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROV
  INTO :V_FILTRO;

  IF (:V_FILTRO IS NULL) THEN
    EXIT;

  -- Datos de la NC ya grabada (mismos que toma PROC_SET_SEMICRECUOPROV_JK3 para un comprobante)
  SELECT CP.FECHA, CP.NRO_COMPROBANTE, TC.CODIGO, CP.TOTAL
  FROM COMPROBANTES_PROVEEDORES CP
  INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE
  WHERE CP.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROV
  INTO :V_FECHA, :V_NRO_COMPROBANTE, :V_CODIGO, :V_TOTAL_NC;

  FOR
    SELECT I.COD_COMPROBANTE_FACTURA, I.MONTO
    FROM SEMI_IMPUTACIONES_NC_PROV I
    WHERE I.FILTRO = :V_FILTRO
    AND I.SELECCIONADO = 1
    AND I.MONTO > 0
    INTO :V_COD_FACTURA, :V_RESTANTE
  DO
  BEGIN
    FOR
      SELECT S.COD_CREDITO_CUOTA, S.COD_CREDITO_PROVEEDOR, S.CUOTA, S.PAGO, S.MONTO_CUOTA
      FROM SEMI_CREDITOS_CUOTAS_PROV S
      WHERE S.TRANSACCION = :V_FILTRO
      AND S.CRED_COD_COMPROBANTE_PROVEE = :V_COD_FACTURA
      ORDER BY S.CUOTA, S.PAGO
      INTO :V_COD_CREDITO_CUOTA, :V_COD_CREDITO_PROVEEDOR, :V_CUOTA, :V_PAGO, :V_MONTO_CUOTA
    DO
    BEGIN
      IF (:V_RESTANTE <= 0) THEN
        LEAVE;

      V_A_IMPUTAR = MINVALUE(:V_RESTANTE, :V_MONTO_CUOTA);

      -- TRANSACCION nula: solo CUOTAS_PROVEEDORES (el lote de SEMI_CREDITOS_CUOTAS_PROV es solo
      -- el snapshot que se recorre)
      EXECUTE PROCEDURE PRV_IMPUTAR_CUOTA_PROV(
        :V_COD_CREDITO_PROVEEDOR, :V_CUOTA, :V_PAGO, NULL, :V_COD_CREDITO_CUOTA,
        :V_A_IMPUTAR, :V_MONTO_CUOTA - :V_A_IMPUTAR, :V_FECHA, NULL, :P_COD_COMPROBANTE_PROV,
        NULL, :V_NRO_COMPROBANTE, NULL, :V_CODIGO);

      V_RESTANTE = :V_RESTANTE - :V_A_IMPUTAR;
    END
  END

  -- Actualizo la tabla de saldo a favor de la NC
  UPDATE SALDOS_A_FAVOR_PROV S SET
    S.SALDO = :V_TOTAL_NC - (SELECT COALESCE(SUM(CU.MONTO_PAGADO), 0)
                             FROM CUOTAS_PROVEEDORES CU
                             WHERE CU.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROV)
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROV;

  DELETE FROM SEMI_IMPUTACIONES_NC_PROV I
  WHERE I.FILTRO = :V_FILTRO;
END^

SET TERM ; ^
