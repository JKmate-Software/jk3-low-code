-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.4 | Server: manual | Aplicado: 2026-09-25
-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.4
-- Requiere 01-semi_imputaciones_nc_prov.sql. Ver design.md D6.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_SEMI_IMPUT_NC_PROV (
    P_FILTRO INTEGER
)
RETURNS (
    COD_COMPROBANTE_FACTURA INTEGER,
    NRO_COMPROBANTE CHAR(15),
    FECHA DATE,
    FECHA_VENCIMIENTO DATE,
    SALDO DECIMAL(18,3),
    SELECCIONADO SMALLINT,
    MONTO DECIMAL(18,3)
)
AS
/*
  Nombre: PROC_LIST_SEMI_IMPUT_NC_PROV
  Descripcion: Lista las facturas del lote de imputacion de una NC de proveedor
    (SEMI_IMPUTACIONES_NC_PROV) para la grilla del modal de ordenescompra, ordenadas por
    vencimiento. Solo lectura.
  Ultima modificacion: 2026-09-25 - ap-ticket-73367-imputar-nc-multiples-facturas (alta)
*/
BEGIN
  FOR
    SELECT I.COD_COMPROBANTE_FACTURA, I.NRO_COMPROBANTE, I.FECHA, I.FECHA_VENCIMIENTO,
      I.SALDO, I.SELECCIONADO, I.MONTO
    FROM SEMI_IMPUTACIONES_NC_PROV I
    WHERE I.FILTRO = :P_FILTRO
    ORDER BY I.FECHA_VENCIMIENTO, I.FECHA, I.COD_COMPROBANTE_FACTURA
    INTO :COD_COMPROBANTE_FACTURA, :NRO_COMPROBANTE, :FECHA, :FECHA_VENCIMIENTO,
      :SALDO, :SELECCIONADO, :MONTO
  DO
    SUSPEND;
END^

SET TERM ; ^
