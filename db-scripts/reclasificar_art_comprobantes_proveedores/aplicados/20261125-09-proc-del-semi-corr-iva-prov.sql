-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Task: 4.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Tarea 6953 | Ticket 73822 | Task: 4.4
-- Crea PROC_DEL_SEMI_CORR_IVA_PROV (público, webservice del mismo nombre): descarta un lote de
-- previsualización (cabecera y renglones) o un renglón puntual. Ver design.md D1. Requiere 01.
-- Inverso: DROP PROCEDURE PROC_DEL_SEMI_CORR_IVA_PROV;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DEL_SEMI_CORR_IVA_PROV (
    P_FILTRO INTEGER,
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_DEL_SEMI_CORR_IVA_PROV
  Descripción: borra el renglón (P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN) del lote P_FILTRO, o todo el lote
    (SEMI_CORR_IVA_RENG_PROV y SEMI_CORR_IVA_PROV) si P_COD_COMPROBANTE_PROVEEDOR es nulo.
  Última modificación: 2026-11-25 - creación (tarea 6953)
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  IF (P_FILTRO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el lote de previsualización.';
    SUSPEND;
    EXIT;
  END

  DELETE FROM SEMI_CORR_IVA_RENG_PROV S
  WHERE S.FILTRO = :P_FILTRO
    AND (:P_COD_COMPROBANTE_PROVEEDOR IS NULL
         OR (S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR AND S.ORDEN = :P_ORDEN));

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL) THEN
    DELETE FROM SEMI_CORR_IVA_PROV S WHERE S.FILTRO = :P_FILTRO;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
