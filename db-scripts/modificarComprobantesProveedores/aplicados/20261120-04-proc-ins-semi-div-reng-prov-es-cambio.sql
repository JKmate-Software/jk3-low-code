-- Change: apt-tarea-6892-cambio-art-contabilizado-mantiene-cc | Task: 2.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PROC_INS_SEMI_DIV_RENG_PROV: agrega P_ES_CAMBIO_ART (al final, obligatorio, sin DEFAULT;
-- NULL = 0) y lo pasa a PRV_VAL_RENG_ORIG_DIV_PROV. Mismas salidas. Ver design.md Decisión 1.
-- Después de aplicarlo, el webservice PROC_INS_SEMI_DIV_RENG_PROV deja de funcionar hasta que su
-- SSQL agregue @P_ES_CAMBIO_ART (task 3.1): actualizarlo inmediatamente.
-- Requiere: 01. Respaldo: rollback/04-proc-ins-semi-div-reng-prov-es-cambio-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_SEMI_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER,
    P_ES_CAMBIO_ART SMALLINT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    ES_CONTABILIZADO SMALLINT,
    COD_CENTRO_COSTO_ORIG INTEGER,
    CENTRO_COSTO_ORIG VARCHAR(50)
)
AS
/*
  Nombre: PROC_INS_SEMI_DIV_RENG_PROV
  Descripción: inicia el staging de la división de un renglón de artículo de un comprobante de
    proveedor (formulario modificarComprobantesProveedores, tarea JKmate 6854; también lo usa el
    cambio de artículo, tarea 6886). Valida que el renglón pueda dividirse o cambiarse de artículo
    (PRV_VAL_RENG_ORIG_DIV_PROV, según P_ES_CAMBIO_ART) y vacía su lote en
    SEMI_DET_DIV_RENGLONES_PROV, descartando una carga anterior que no se confirmó. Con RESULTADO 1
    devuelve además si el comprobante está contabilizado y el centro de costo del renglón original
    (tarea 6892). Con RESULTADO 0 el formulario no abre el modal.
  Parámetros: P_ES_CAMBIO_ART = 1 desde el cambio de artículo, 0 (o NULL) desde la división.
  Ultima modificación: 2026-11-20 - P_ES_CAMBIO_ART (tarea 6892, ajuste)
*/
DECLARE VARIABLE V_ERROR VARCHAR(500);
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el comprobante y el renglón.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 V.MENSAJE_ERROR
  FROM PRV_VAL_RENG_ORIG_DIV_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN,
                                  COALESCE(:P_ES_CAMBIO_ART, 0)) V
  INTO :V_ERROR;
  IF (V_ERROR IS NOT NULL) THEN
  BEGIN
    MENSAJE_ERROR = V_ERROR;
    SUSPEND;
    EXIT;
  END

  DELETE FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN;

  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :ES_CONTABILIZADO;

  SELECT D.COD_CENTRO_COSTO, CC.DESCRIPCION
  FROM DET_COMPROBANTES_PROVEEDORES D
  LEFT JOIN CENTROS_COSTOS CC ON CC.COD_CENTRO_COSTO = D.COD_CENTRO_COSTO
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :COD_CENTRO_COSTO_ORIG, :CENTRO_COSTO_ORIG;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
