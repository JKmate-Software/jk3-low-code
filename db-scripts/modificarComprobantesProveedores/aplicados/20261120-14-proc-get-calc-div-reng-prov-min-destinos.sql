-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2b.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PROC_GET_CALC_DIV_RENG_PROV (misma firma): pasa P_MIN_DESTINOS = 2 explícito a
-- PRV_CALC_DIV_RENGLON_PROV, antes de quitarle el DEFAULT (script 16). Ver design.md Decisión 9.
-- Respaldo: rollback/14-proc-get-calc-div-reng-prov-min-destinos-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CALC_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER)
RETURNS (
    RESULTADO           SMALLINT,
    MENSAJE_ERROR       VARCHAR(500),
    NRO_RENGLON         INTEGER,
    COD_ARTICULO        VARCHAR(50),
    DETALLE             VARCHAR(100),
    TOTAL               NUMERIC(18,3),
    NETO                NUMERIC(18,3),
    IVA                 NUMERIC(18,3),
    IMPUESTO            NUMERIC(18,3),
    NO_GRAVADO          NUMERIC(18,3),
    EXENTO              NUMERIC(18,3),
    PERCEPCION_IVA      NUMERIC(18,3),
    PERCEPCION_IMPUESTO NUMERIC(18,3),
    COD_CENTRO_COSTO    INTEGER,
    CENTRO_COSTO        VARCHAR(50))
AS
/*
  Nombre: PROC_GET_CALC_DIV_RENG_PROV
  Descripción: previsualiza la división de un renglón de artículo de un comprobante de proveedor
    con los destinos cargados en el staging SEMI_DET_DIV_RENGLONES_PROV (formulario
    modificarComprobantesProveedores, tarea JKmate 6854). No escribe nada.
    Si la validación falla devuelve una fila con RESULTADO 0 y MENSAJE_ERROR; si no, una fila por
    destino con RESULTADO 1 y su centro de costo efectivo (tarea 6892).
  Última modificación: 2026-11-20 - P_MIN_DESTINOS explícito (tarea 6892)
*/
BEGIN
  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe indicar el comprobante y el renglón a dividir.';
    SUSPEND;
    EXIT;
  END

  FOR SELECT C.NRO_RENGLON, C.COD_ARTICULO, C.DETALLE, C.TOTAL, C.NETO, C.IVA, C.IMPUESTO,
             C.NO_GRAVADO, C.EXENTO, C.PERCEPCION_IVA, C.PERCEPCION_IMPUESTO, C.MENSAJE_ERROR,
             C.COD_CENTRO_COSTO, C.CENTRO_COSTO
      FROM PRV_CALC_DIV_RENGLON_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN, 2) C
      INTO :NRO_RENGLON, :COD_ARTICULO, :DETALLE, :TOTAL, :NETO, :IVA, :IMPUESTO,
           :NO_GRAVADO, :EXENTO, :PERCEPCION_IVA, :PERCEPCION_IMPUESTO, :MENSAJE_ERROR,
           :COD_CENTRO_COSTO, :CENTRO_COSTO
  DO
  BEGIN
    IF (MENSAJE_ERROR IS NOT NULL) THEN
      RESULTADO = 0;
    ELSE
    BEGIN
      RESULTADO = 1;
      MENSAJE_ERROR = '';
    END
    SUSPEND;
  END
END^

SET TERM ; ^
