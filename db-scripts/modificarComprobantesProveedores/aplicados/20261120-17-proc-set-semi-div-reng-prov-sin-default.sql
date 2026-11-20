-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 3.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PROC_SET_SEMI_DIV_RENG_PROV: P_COD_CENTRO_COSTO pasa a obligatorio (sin DEFAULT NULL; el
-- editor SQLHammer elimina los DEFAULT). Aplicar después de 3.1 (SSQL del webservice con
-- @P_COD_CENTRO_COSTO). El resto, igual al script 07. Ver design.md Decisiones 2 y 9.
-- Respaldo: rollback/17-proc-set-semi-div-reng-prov-sin-default-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_SEMI_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER,
    P_COD_ARTICULO              VARCHAR(50),
    P_TOTAL                     NUMERIC(18,3),
    P_COD_CENTRO_COSTO          INTEGER)
RETURNS (
    RESULTADO     SMALLINT,
    MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_SET_SEMI_DIV_RENG_PROV
  Descripción: agrega un artículo destino al staging de la división de un renglón de un
    comprobante de proveedor (formulario modificarComprobantesProveedores, tarea JKmate 6854). Si
    el artículo ya estaba en el lote, reemplaza su total y su centro de costo. Solo valida el
    destino (artículo existente, total > 0, centro de costo existente); las reglas de conjunto
    (cantidad, suma, cuenta contable) las valida PRV_CALC_DIV_RENGLON_PROV al calcular y al
    confirmar. P_COD_CENTRO_COSTO NULL = el del renglón original; si el comprobante está
    contabilizado se ignora y se graba NULL (tarea 6892).
  Parámetros: todos obligatorios (sin DEFAULT); P_COD_CENTRO_COSTO admite NULL.
  Última modificación: 2026-11-20 - P_COD_CENTRO_COSTO sin DEFAULT (tarea 6892)
*/
DECLARE VARIABLE V_ES_CONTAB SMALLINT;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el comprobante y el renglón a dividir.';
    SUSPEND;
    EXIT;
  END
  IF (TRIM(COALESCE(P_COD_ARTICULO, '')) = '') THEN
  BEGIN
    MENSAJE_ERROR = 'Debe seleccionar un artículo.';
    SUSPEND;
    EXIT;
  END
  IF (NOT EXISTS (SELECT 1 FROM ARTICULOS A WHERE A.COD_ARTICULO = :P_COD_ARTICULO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El artículo ' || :P_COD_ARTICULO || ' no existe.';
    SUSPEND;
    EXIT;
  END
  IF (COALESCE(P_TOTAL, 0) <= 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El total del artículo ' || :P_COD_ARTICULO || ' debe ser mayor a 0.';
    SUSPEND;
    EXIT;
  END
  IF (P_COD_CENTRO_COSTO IS NOT NULL AND
      NOT EXISTS (SELECT 1 FROM CENTROS_COSTOS CC WHERE CC.COD_CENTRO_COSTO = :P_COD_CENTRO_COSTO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El centro de costo ' || :P_COD_CENTRO_COSTO || ' no existe.';
    SUSPEND;
    EXIT;
  END

  /* Comprobante contabilizado: el centro de costo queda el del original */
  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;
  IF (V_ES_CONTAB = 1) THEN
    P_COD_CENTRO_COSTO = NULL;

  UPDATE OR INSERT INTO SEMI_DET_DIV_RENGLONES_PROV (
    COD_SEMI_DET_DIV_RENGLON_PROV, COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO, TOTAL,
    COD_CENTRO_COSTO)
  VALUES (
    COALESCE((SELECT S.COD_SEMI_DET_DIV_RENGLON_PROV
              FROM SEMI_DET_DIV_RENGLONES_PROV S
              WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
                AND S.ORDEN = :P_ORDEN
                AND S.COD_ARTICULO = :P_COD_ARTICULO),
             GEN_ID(GEN_SEMI_DET_DIV_RENGLONES_PROV, 1)),
    :P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN, :P_COD_ARTICULO, :P_TOTAL,
    :P_COD_CENTRO_COSTO)
  MATCHING (COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
