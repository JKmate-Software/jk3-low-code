-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.3 | Server: manual | Aplicado: 2026-09-25
-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.3
-- Requiere 01-semi_imputaciones_nc_prov.sql. Ver design.md D5.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_SEMI_IMPUT_NC_PROV (
    P_FILTRO INTEGER,
    P_COD_COMPROBANTE_FACTURA INTEGER,
    P_SELECCIONADO SMALLINT,
    P_MONTO DECIMAL(18,3)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    IMPUTADO DECIMAL(18,3),
    REMANENTE DECIMAL(18,3)
)
AS
/*
  Nombre: PROC_SET_SEMI_IMPUT_NC_PROV
  Descripcion: Selecciona o deselecciona una factura del lote de imputacion de una NC de proveedor
    (SEMI_IMPUTACIONES_NC_PROV). Con P_SELECCIONADO = 1 valida que la factura pertenezca al lote,
    que 0 < P_MONTO <= SALDO y que la suma de montos seleccionados del lote (reemplazando el de esta
    factura) no supere el TOTAL de la NC; recien despues actualiza. Con P_SELECCIONADO = 0 deja
    SELECCIONADO = 0 y MONTO = 0; si P_COD_COMPROBANTE_FACTURA es nulo deselecciona todo el lote
    (Omitir). Devuelve el total imputado y el remanente del lote.
  Ultima modificacion: 2026-09-25 - ap-ticket-73367-imputar-nc-multiples-facturas (alta)
*/
DECLARE VARIABLE V_TOTAL_NC DECIMAL(18,3);
DECLARE VARIABLE V_SALDO DECIMAL(18,3);
DECLARE VARIABLE V_NRO_COMPROBANTE CHAR(15);
DECLARE VARIABLE V_OTROS DECIMAL(18,3);
DECLARE VARIABLE V_EXISTE SMALLINT;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  IMPUTADO = NULL;
  REMANENTE = NULL;
  V_EXISTE = 0;

  -- Validaciones
  IF (:P_FILTRO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el lote de imputacion';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 1, S.TOTAL
  FROM SEMI_COMPROBANTES_PROVEEDORES S
  WHERE S.FILTRO_IMPUTACION = :P_FILTRO
  INTO :V_EXISTE, :V_TOTAL_NC;

  IF (:V_EXISTE = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la nota de credito del lote de imputacion';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:P_SELECCIONADO, 0) = 1) THEN
  BEGIN
    IF (:P_COD_COMPROBANTE_FACTURA IS NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'Falta indicar la factura a imputar';
      SUSPEND;
      EXIT;
    END

    V_EXISTE = 0;

    SELECT 1, I.SALDO, I.NRO_COMPROBANTE
    FROM SEMI_IMPUTACIONES_NC_PROV I
    WHERE I.FILTRO = :P_FILTRO
    AND I.COD_COMPROBANTE_FACTURA = :P_COD_COMPROBANTE_FACTURA
    INTO :V_EXISTE, :V_SALDO, :V_NRO_COMPROBANTE;

    IF (:V_EXISTE = 0) THEN
    BEGIN
      MENSAJE_ERROR = 'La factura no pertenece al lote de imputacion';
      SUSPEND;
      EXIT;
    END

    IF (:P_MONTO IS NULL OR :P_MONTO <= 0) THEN
    BEGIN
      MENSAJE_ERROR = 'El importe a imputar debe ser mayor a 0';
      SUSPEND;
      EXIT;
    END

    IF (:P_MONTO > :V_SALDO) THEN
    BEGIN
      MENSAJE_ERROR = 'El importe a imputar supera el saldo de la factura ' || TRIM(:V_NRO_COMPROBANTE);
      SUSPEND;
      EXIT;
    END

    SELECT COALESCE(SUM(I.MONTO), 0)
    FROM SEMI_IMPUTACIONES_NC_PROV I
    WHERE I.FILTRO = :P_FILTRO
    AND I.SELECCIONADO = 1
    AND I.COD_COMPROBANTE_FACTURA <> :P_COD_COMPROBANTE_FACTURA
    INTO :V_OTROS;

    IF (:V_OTROS + :P_MONTO > COALESCE(:V_TOTAL_NC, 0)) THEN
    BEGIN
      MENSAJE_ERROR = 'La suma de los importes a imputar supera el total de la nota de credito';
      SUSPEND;
      EXIT;
    END

    -- Escritura
    UPDATE SEMI_IMPUTACIONES_NC_PROV I SET
      I.SELECCIONADO = 1,
      I.MONTO = :P_MONTO
    WHERE I.FILTRO = :P_FILTRO
    AND I.COD_COMPROBANTE_FACTURA = :P_COD_COMPROBANTE_FACTURA;
  END
  ELSE
  BEGIN
    UPDATE SEMI_IMPUTACIONES_NC_PROV I SET
      I.SELECCIONADO = 0,
      I.MONTO = 0
    WHERE I.FILTRO = :P_FILTRO
    AND (:P_COD_COMPROBANTE_FACTURA IS NULL OR I.COD_COMPROBANTE_FACTURA = :P_COD_COMPROBANTE_FACTURA);
  END

  SELECT COALESCE(SUM(I.MONTO), 0)
  FROM SEMI_IMPUTACIONES_NC_PROV I
  WHERE I.FILTRO = :P_FILTRO
  AND I.SELECCIONADO = 1
  INTO :IMPUTADO;

  REMANENTE = COALESCE(:V_TOTAL_NC, 0) - :IMPUTADO;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
