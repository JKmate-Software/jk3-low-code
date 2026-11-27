-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Task: 4.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Tarea 6953 | Ticket 73822 | Task: 4.3
-- Crea PROC_SEL_SEMI_CORR_IVA_PROV (público, webservice del mismo nombre): fija SELECCION de un renglón del
-- lote o de todo el lote. Los excluidos no se seleccionan. Ver design.md D1. Requiere 01.
-- Inverso: DROP PROCEDURE PROC_SEL_SEMI_CORR_IVA_PROV;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SEL_SEMI_CORR_IVA_PROV (
    P_FILTRO INTEGER,
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER,
    P_SELECCION SMALLINT
)
RETURNS (
    SELECCIONADOS INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_SEL_SEMI_CORR_IVA_PROV
  Descripción: fija (no alterna) SELECCION = P_SELECCION en el renglón (P_COD_COMPROBANTE_PROVEEDOR,
    P_ORDEN) del lote P_FILTRO, o en todo el lote si P_COD_COMPROBANTE_PROVEEDOR es nulo. Solo afecta a
    los renglones con CASO 'CORRIGE'. Devuelve cuántos quedaron seleccionados en el lote.
  Última modificación: 2026-11-25 - creación (tarea 6953)
*/
BEGIN
  SELECCIONADOS = 0;
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  IF (P_FILTRO IS NULL OR P_SELECCION IS NULL OR P_SELECCION NOT IN (0, 1)) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el lote y la selección (0 o 1).';
    SUSPEND;
    EXIT;
  END

  UPDATE SEMI_CORR_IVA_RENG_PROV S
  SET S.SELECCION = :P_SELECCION
  WHERE S.FILTRO = :P_FILTRO
    AND S.CASO = 'CORRIGE'
    AND (:P_COD_COMPROBANTE_PROVEEDOR IS NULL
         OR (S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR AND S.ORDEN = :P_ORDEN));

  SELECT COUNT(*) FROM SEMI_CORR_IVA_RENG_PROV S
  WHERE S.FILTRO = :P_FILTRO AND S.SELECCION = 1
  INTO :SELECCIONADOS;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
