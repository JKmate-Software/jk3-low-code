-- Change: ap-ticket-75240-impuesto-alicuotas-semi | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-09
-- Modifica un objeto existente: respaldo en rollback/01-PROC_INSERT_SEMI_DET_PROV_ALI-rollback.sql (task 1.1)
-- Unico cambio respecto del estado actual: MONTO_IVA de cada alicuota segun su tipo (ticket 75240).
--   IVA -> IVA de la linea (como antes); impuesto -> IMPUESTO de la linea;
--   percepciones -> PERCEP_IVA / PERCEP_IMPUESTO de la funcion de alicuotas.
-- Ademas: encabezado de comentario y se quitan variables declaradas sin uso.
-- Antes se grababa el IVA de la linea en todas las alicuotas, y el impuesto no llegaba al asiento.
-- Misma firma: no afecta al webservice insSemiDetAlicuotas.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INSERT_SEMI_DET_PROV_ALI (
    PCOD_COMPROBANTE_PROV INTEGER,
    ES_NETO SMALLINT
)
RETURNS (
    ERROR VARCHAR(100),
    RESULTADO SMALLINT
)
AS
/*
  Nombre: PROC_INSERT_SEMI_DET_PROV_ALI
  Descripcion: Genera las alicuotas (SEMI_DET_COMP_PROV_ALICUOTAS) de cada linea del comprobante de
               proveedor semi que todavia no las tiene y actualiza los totales. MONTO_IVA se toma
               segun el tipo de alicuota: IVA de la linea, IMPUESTO de la linea, o la percepcion
               calculada por JKMT_TOTAL_IMP_ART_PROV_NU / PROC_TOTAL_IMP_CONCEPTO_PROV.
  Ultima modificacion: 2026-12-07 - ticket 75240 (ap-ticket-75240-impuesto-alicuotas-semi)
*/
    DECLARE VARIABLE COD_ARTICULO VARCHAR(50);
    DECLARE VARIABLE NETO NUMERIC(13,3);
    DECLARE VARIABLE COD_CONCEPTO_COMPRA INTEGER;
    DECLARE VARIABLE ORDEN INTEGER;
    DECLARE VARIABLE COD_PROVEEDOR INTEGER;
    DECLARE VARIABLE FECHA DATE;
    DECLARE VARIABLE MONTO_IVA NUMERIC(13,3);
    DECLARE VARIABLE MONTO_IMPUESTO NUMERIC(13,3);
    DECLARE VARIABLE DESCRIPCION VARCHAR(50);
    DECLARE VARIABLE TOTAL_DET DOUBLE PRECISION;
BEGIN
--GEN_CONTADOR Se reinicia constantemente;

--  IMPORTE valor o porcentaje de la alicuota aplicada
--  MONTO_IVA valor calculado, lo que deberia ser
--  IVA_BASE valor modificable; el valor real en el papel
    DESCRIPCION = SUBSTRING(:DESCRIPCION FROM 1 FOR 49);
    ERROR='NO SE PUEDEN INGRESAR LAS ALICUOTAS PROVEEDORE';
    RESULTADO=0;

    SELECT MAX(S.ORDEN) FROM SEMI_DET_COMP_PROV_ALICUOTAS S
        WHERE S.COD_COMPROBANTE_PROVEEDOR=:PCOD_COMPROBANTE_PROV
    INTO :ORDEN;
    IF (:ORDEN IS NULL) THEN
        ORDEN=0;
    EXECUTE STATEMENT 'SET GENERATOR GEN_CONTADOR TO '||:ORDEN||';';

    SELECT S.COD_PROVEEDOR, S.FECHA FROM SEMI_COMPROBANTES_PROVEEDORES S
    WHERE S.COD_COMPROBANTE_PROVEEDOR=:PCOD_COMPROBANTE_PROV
    INTO :COD_PROVEEDOR, :FECHA;

    FOR
        SELECT D.COD_ARTICULO, D.NETO, D.COD_CONCEPTO_COMPRA, D.ORDEN, D.TOTAL,
               COALESCE(D.IVA, 0), COALESCE(D.IMPUESTO, 0)
        FROM SEMI_DET_COMPROBANTES_PROV D
        WHERE D.COD_COMPROBANTE_PROVEEDOR = :PCOD_COMPROBANTE_PROV
        AND D.NETO > 0
        INTO :COD_ARTICULO, :NETO, :COD_CONCEPTO_COMPRA, :ORDEN, :TOTAL_DET,
             :MONTO_IVA, :MONTO_IMPUESTO
    DO
    BEGIN
        SELECT FIRST 1 1 FROM SEMI_DET_COMP_PROV_ALICUOTAS S
        WHERE S.COD_COMPROBANTE_PROVEEDOR=:PCOD_COMPROBANTE_PROV AND S.ORDEN_DETALLE=:ORDEN
        INTO :RESULTADO;

        IF (:RESULTADO <> 1) THEN
        BEGIN
          IF (:COD_ARTICULO IS NOT NULL) THEN
          BEGIN
            INSERT INTO SEMI_DET_COMP_PROV_ALICUOTAS
            (COD_COMPROBANTE_PROVEEDOR, ORDEN_DETALLE, ORDEN,
              COD_ALICUOTA, COD_TIPO_ALICUOTA, IMPORTE,
              DESCRIPCION, ES_IVA, ES_PERCEPCION, IVA_BASE, MONTO_IVA)
            SELECT :PCOD_COMPROBANTE_PROV, :ORDEN, GEN_ID(GEN_CONTADOR, 1),
                    K.COD_ALICUOTA, K.COD_TIPO_ALICUOTA, K.PORCENTAJE,
                    K.DESCRIPCION_ALICUOTA, K.ES_IVA, K.ES_PERCEPCION, :NETO,
                    CASE
                      WHEN K.ES_PERCEPCION = 1 AND K.ES_IVA = 1 THEN COALESCE(K.PERCEP_IVA, 0)
                      WHEN K.ES_PERCEPCION = 1 THEN COALESCE(K.PERCEP_IMPUESTO, 0)
                      WHEN K.ES_IVA = 1 THEN :MONTO_IVA
                      ELSE :MONTO_IMPUESTO
                    END
              FROM JKMT_TOTAL_IMP_ART_PROV_NU(:COD_ARTICULO, :NETO, :COD_PROVEEDOR, :FECHA, :TOTAL_DET) K
              WHERE K.COD_ALICUOTA IS NOT NULL;
          END
          ELSE IF (:COD_CONCEPTO_COMPRA IS NOT NULL) THEN
          BEGIN
            INSERT INTO SEMI_DET_COMP_PROV_ALICUOTAS
            (COD_COMPROBANTE_PROVEEDOR, ORDEN_DETALLE, ORDEN,
              COD_ALICUOTA, COD_TIPO_ALICUOTA, IMPORTE,
              DESCRIPCION, ES_IVA, ES_PERCEPCION, IVA_BASE, MONTO_IVA)
            SELECT :PCOD_COMPROBANTE_PROV, :ORDEN, GEN_ID(GEN_CONTADOR, 1),
                    K.COD_ALICUOTA, K.COD_TIPO_ALICUOTA, K.PORCENTAJE,
                    K.DESCRIPCION_ALICUOTA, K.ES_IVA, K.ES_PERCEPCION, :NETO,
                    CASE
                      WHEN K.ES_PERCEPCION = 1 AND K.ES_IVA = 1 THEN COALESCE(K.PERCEP_IVA, 0)
                      WHEN K.ES_PERCEPCION = 1 THEN COALESCE(K.PERCEP_IMPUESTO, 0)
                      WHEN K.ES_IVA = 1 THEN :MONTO_IVA
                      ELSE :MONTO_IMPUESTO
                    END
              FROM PROC_TOTAL_IMP_CONCEPTO_PROV(:COD_CONCEPTO_COMPRA, :NETO, :COD_PROVEEDOR,
                    :FECHA) K
              WHERE K.COD_ALICUOTA IS NOT NULL;
          END
        END
    END

    EXECUTE PROCEDURE PROC_SET_SEMI_PROV_ACT_TOTALES(:PCOD_COMPROBANTE_PROV);

    ERROR=NULL;
    RESULTADO=1;
    SUSPEND;
END^

SET TERM ; ^
