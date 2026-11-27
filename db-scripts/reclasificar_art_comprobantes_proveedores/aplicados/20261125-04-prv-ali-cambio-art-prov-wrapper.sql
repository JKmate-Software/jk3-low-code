-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Task: 3.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Tarea 6953 | Ticket 73822 | Task: 3.2
-- Modifica PRV_ALI_CAMBIO_ART_PROV (misma firma y misma salida): pasa a ser un wrapper de
-- PRV_DESGLOSE_RENG_PROV con el artículo destino del staging SEMI_DET_DIV_RENGLONES_PROV, para que el cambio
-- de artículo (modificarComprobantesProveedores) y la corrección de IVA usen una sola definición del cálculo.
-- Ver design.md D2. Requiere 02.
-- Respaldo previo (task 3.1): rollback/04-prv-ali-cambio-art-prov-wrapper-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_ALI_CAMBIO_ART_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER
)
RETURNS (
    COD_TIPO_ALICUOTA INTEGER,
    COD_ALICUOTA INTEGER,
    DESCRIPCION_ALICUOTA VARCHAR(60),
    ES_IVA SMALLINT,
    ES_PERCEPCION SMALLINT,
    IVA NUMERIC(18, 3),
    IMPUESTO NUMERIC(18, 3),
    EXENTO NUMERIC(18, 3),
    NO_GRAVADO NUMERIC(18, 3),
    PERCEPCION NUMERIC(18, 3),
    BASE NUMERIC(18, 3)
)
AS
/*
  Nombre: PRV_ALI_CAMBIO_ART_PROV
  Descripción: devuelve, por alícuota, los impuestos que da el artículo nuevo del cambio de
    artículo de un renglón (destino único de SEMI_DET_DIV_RENGLONES_PROV) sobre la base del
    renglón original, BASE = TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO. El cálculo es el de
    PRV_DESGLOSE_RENG_PROV (tarea 6953), que también usa la corrección de IVA. No escribe nada.
  Precondiciones: el renglón existe y el destino está cargado en SEMI_DET_DIV_RENGLONES_PROV
    (lo validó PRV_CALC_DIV_RENGLON_PROV).
  Postcondiciones: una fila por fila de JKMT_TOTAL_IMP_ART_PROV_INV, con IVA, IMPUESTO, EXENTO,
    NO_GRAVADO y PERCEPCION (PERCEP_IVA + PERCEP_IMPUESTO) redondeados a 2 y la BASE usada. Sin
    filas si BASE <= 0 o si el artículo no devuelve nada.
  Última modificación: 2026-11-25 - wrapper de PRV_DESGLOSE_RENG_PROV (tarea 6953)
*/
DECLARE VARIABLE V_ART_DEST VARCHAR(50);
BEGIN
  SELECT MAX(S.COD_ARTICULO)
  FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN
  INTO :V_ART_DEST;

  IF (V_ART_DEST IS NULL) THEN
    EXIT;

  FOR SELECT G.COD_TIPO_ALICUOTA, G.COD_ALICUOTA, G.DESCRIPCION_ALICUOTA, G.ES_IVA, G.ES_PERCEPCION,
             G.IVA, G.IMPUESTO, G.EXENTO, G.NO_GRAVADO, G.PERCEPCION, G.BASE
      FROM PRV_DESGLOSE_RENG_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN, :V_ART_DEST) G
      INTO :COD_TIPO_ALICUOTA, :COD_ALICUOTA, :DESCRIPCION_ALICUOTA, :ES_IVA, :ES_PERCEPCION,
           :IVA, :IMPUESTO, :EXENTO, :NO_GRAVADO, :PERCEPCION, :BASE
  DO
    SUSPEND;
END^

SET TERM ; ^
