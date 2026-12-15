-- Change: apt-tarea-6892-cambio-art-contabilizado-mantiene-cc | Task: 2.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PRV_CALC_CAMBIO_ART_PROV (misma firma y salidas), sobre la versión del script 03: en un
-- contabilizado, la misma alícuota se compara contra los impuestos GRABADOS en el renglón original,
-- no contra la configuración actual del artículo original (que puede no coincidir con lo grabado:
-- caso 7327, EDIF-1056 configurado Exento con IVA grabado). Sobre la base gravable del renglón,
-- JKMT_TOTAL_IMP_ART_PROV_INV del artículo nuevo tiene que dar IVA e IMPUESTO iguales a los grabados
-- (tolerancia 0,01) y nada exento ni no gravado. Ver design.md Decisión 2.
-- Respaldo: rollback/06-prv-calc-cambio-art-prov-alicuota-renglon-rollback.sql (versión del 03).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_CALC_CAMBIO_ART_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER
)
RETURNS (
    COD_ARTICULO VARCHAR(50),
    DETALLE VARCHAR(100),
    CANTIDAD NUMERIC(18, 3),
    IMPORTE NUMERIC(18, 3),
    TOTAL NUMERIC(18, 3),
    NETO NUMERIC(18, 3),
    IVA NUMERIC(18, 3),
    IMPUESTO NUMERIC(18, 3),
    NO_GRAVADO NUMERIC(18, 3),
    EXENTO NUMERIC(18, 3),
    PERCEPCION_IVA NUMERIC(18, 3),
    PERCEPCION_IMPUESTO NUMERIC(18, 3),
    MENSAJE_ERROR VARCHAR(500),
    COD_CENTRO_COSTO INTEGER,
    CENTRO_COSTO VARCHAR(50)
)
AS
/*
  Nombre: PRV_CALC_CAMBIO_ART_PROV
  Descripción: valida y calcula el cambio de artículo de un renglón de un comprobante de proveedor
    (tarea JKmate 6886) con el único destino cargado en SEMI_DET_DIV_RENGLONES_PROV. Reusa el
    cálculo de la división (PRV_CALC_DIV_RENGLON_PROV con P_MIN_DESTINOS = 1) y agrega la cantidad
    del original y el precio unitario. Si el comprobante está contabilizado, exige que el artículo
    nuevo dé los mismos impuestos que tiene grabados el renglón original y devuelve los importes del
    original, para que el renglón siga cuadrando con el asiento contable (tarea 6892, ajuste).
    No escribe nada.
  Precondiciones: el lote del renglón tiene el destino cargado por PROC_SET_CAMBIO_ART_RENG_PROV.
  Postcondiciones: con error, una sola fila con MENSAJE_ERROR y el resto en NULL. Si no, una fila
    con MENSAJE_ERROR NULL, TOTAL igual al del original, CANTIDAD la del original y el centro de
    costo efectivo (COD_CENTRO_COSTO / CENTRO_COSTO) que devuelve PRV_CALC_DIV_RENGLON_PROV.
    No contabilizado: IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3) con los importes
    recalculados. Contabilizado: IMPORTE, NETO, IVA, IMPUESTO, NO_GRAVADO, EXENTO y percepciones
    iguales a los del renglón original.
  Misma alícuota (contabilizado): sobre la base gravable del renglón original (TOTAL - NO_GRAVADO -
    EXENTO - percepciones), JKMT_TOTAL_IMP_ART_PROV_INV del artículo nuevo devuelve IVA e IMPUESTO
    iguales a los grabados en el renglón (diferencia de hasta 0,01 por redondeo) y nada exento ni no
    gravado. Se compara contra lo grabado, no contra la configuración actual del artículo original,
    que puede haber cambiado. Sin base gravable no se compara.
  Nota: no usa una excepción EX_ porque Firebird 3 no permite leer el texto de una excepción
    atrapada, y los públicos necesitan devolverlo en MENSAJE_ERROR (mismo criterio que la 6854).
  Ultima modificación: 2026-11-20 - contabilizado: misma alícuota contra los impuestos grabados en
    el renglón (tarea 6892, ajuste)
*/
DECLARE VARIABLE V_CANT_DEST      INTEGER;
DECLARE VARIABLE V_ART_ORIG       VARCHAR(50);
DECLARE VARIABLE V_ART_DEST       VARCHAR(50);
DECLARE VARIABLE V_BASE           NUMERIC(18,3);
DECLARE VARIABLE V_ES_CONTAB      SMALLINT;
DECLARE VARIABLE V_COD_PROVEEDOR  INTEGER;
DECLARE VARIABLE V_FECHA          VARCHAR(12);
DECLARE VARIABLE V_O_IMPORTE      NUMERIC(18,3);
DECLARE VARIABLE V_O_TOTAL        NUMERIC(18,3);
DECLARE VARIABLE V_O_NETO         NUMERIC(18,3);
DECLARE VARIABLE V_O_IVA          NUMERIC(18,3);
DECLARE VARIABLE V_O_IMPUESTO     NUMERIC(18,3);
DECLARE VARIABLE V_O_NO_GRAV      NUMERIC(18,3);
DECLARE VARIABLE V_O_EXENTO       NUMERIC(18,3);
DECLARE VARIABLE V_O_PERC_IVA     NUMERIC(18,3);
DECLARE VARIABLE V_O_PERC_IMP     NUMERIC(18,3);
DECLARE VARIABLE V_BASE_ORIG      NUMERIC(18,3);
DECLARE VARIABLE V_N_S_IVA        NUMERIC(18,2);
DECLARE VARIABLE V_N_S_IMP        NUMERIC(18,2);
DECLARE VARIABLE V_N_S_EXENTO     NUMERIC(18,2);
DECLARE VARIABLE V_N_S_NO_GRAV    NUMERIC(18,2);
BEGIN
  MENSAJE_ERROR = NULL;

  SELECT COUNT(*), MAX(S.COD_ARTICULO)
  FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN
  INTO :V_CANT_DEST, :V_ART_DEST;

  IF (V_CANT_DEST <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe elegir el artículo nuevo.';
    SUSPEND;
    EXIT;
  END

  SELECT D.COD_ARTICULO, D.CANTIDAD, D.IMPORTE, D.TOTAL, COALESCE(D.NETO, 0),
         COALESCE(D.IVA, 0), COALESCE(D.IMPUESTO, 0),
         COALESCE(D.NO_GRAVADO, 0), COALESCE(D.EXENTO, 0),
         COALESCE(D.PERCEPCION_IVA, 0), COALESCE(D.PERCEPCION_IMPUESTO, 0)
  FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_ART_ORIG, :CANTIDAD, :V_O_IMPORTE, :V_O_TOTAL, :V_O_NETO,
       :V_O_IVA, :V_O_IMPUESTO,
       :V_O_NO_GRAV, :V_O_EXENTO,
       :V_O_PERC_IVA, :V_O_PERC_IMP;

  IF (V_ART_DEST = V_ART_ORIG) THEN
  BEGIN
    CANTIDAD = NULL;
    MENSAJE_ERROR = 'El artículo nuevo debe ser distinto del artículo actual del renglón.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;

  /* Validaciones del renglón y del destino, cálculo de impuestos y centro de costo efectivo: los
     de la división */
  FOR SELECT C.COD_ARTICULO, C.DETALLE, C.TOTAL, C.NETO, C.IVA, C.IMPUESTO, C.NO_GRAVADO,
             C.EXENTO, C.PERCEPCION_IVA, C.PERCEPCION_IMPUESTO, C.MENSAJE_ERROR,
             C.COD_CENTRO_COSTO, C.CENTRO_COSTO
      FROM PRV_CALC_DIV_RENGLON_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN, 1) C
      INTO :COD_ARTICULO, :DETALLE, :TOTAL, :NETO, :IVA, :IMPUESTO, :NO_GRAVADO,
           :EXENTO, :PERCEPCION_IVA, :PERCEPCION_IMPUESTO, :MENSAJE_ERROR,
           :COD_CENTRO_COSTO, :CENTRO_COSTO
  DO
  BEGIN
    IF (MENSAJE_ERROR IS NOT NULL) THEN
    BEGIN
      CANTIDAD = NULL;
      SUSPEND;
      EXIT;
    END

    IF (COALESCE(CANTIDAD, 0) <= 0) THEN
    BEGIN
      COD_ARTICULO = NULL; DETALLE = NULL; TOTAL = NULL; NETO = NULL; IVA = NULL; IMPUESTO = NULL;
      NO_GRAVADO = NULL; EXENTO = NULL; PERCEPCION_IVA = NULL; PERCEPCION_IMPUESTO = NULL;
      CANTIDAD = NULL; COD_CENTRO_COSTO = NULL; CENTRO_COSTO = NULL;
      MENSAJE_ERROR = 'El renglón no tiene una cantidad válida. No se puede cambiar el artículo.';
      SUSPEND;
      EXIT;
    END

    IF (V_ES_CONTAB = 1) THEN
    BEGIN
      /* Contabilizado: el artículo nuevo tiene que dar, sobre la base gravable del renglón, los
         mismos impuestos que el renglón tiene grabados (no los de la configuración actual del
         artículo original) */
      V_BASE_ORIG = V_O_TOTAL - V_O_NO_GRAV - V_O_EXENTO - V_O_PERC_IVA - V_O_PERC_IMP;
      IF (V_BASE_ORIG > 0) THEN
      BEGIN
        SELECT C.COD_PROVEEDOR, CAST(C.FECHA AS VARCHAR(12))
        FROM COMPROBANTES_PROVEEDORES C
        WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        INTO :V_COD_PROVEEDOR, :V_FECHA;

        SELECT ROUND(COALESCE(SUM(N.IVA), 0), 2), ROUND(COALESCE(SUM(N.IMPUESTO), 0), 2),
               ROUND(COALESCE(SUM(N.EXENTO), 0), 2), ROUND(COALESCE(SUM(N.NO_GRAVADO), 0), 2)
        FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_DEST, :V_BASE_ORIG, :V_COD_PROVEEDOR, :V_FECHA) N
        INTO :V_N_S_IVA, :V_N_S_IMP, :V_N_S_EXENTO, :V_N_S_NO_GRAV;

        IF (ABS(V_N_S_IVA - V_O_IVA) > 0.01 OR ABS(V_N_S_IMP - V_O_IMPUESTO) > 0.01
            OR V_N_S_EXENTO <> 0 OR V_N_S_NO_GRAV <> 0) THEN
        BEGIN
          COD_ARTICULO = NULL; DETALLE = NULL; TOTAL = NULL; NETO = NULL; IVA = NULL; IMPUESTO = NULL;
          NO_GRAVADO = NULL; EXENTO = NULL; PERCEPCION_IVA = NULL; PERCEPCION_IMPUESTO = NULL;
          CANTIDAD = NULL; COD_CENTRO_COSTO = NULL; CENTRO_COSTO = NULL;
          MENSAJE_ERROR = 'El comprobante está contabilizado y el artículo ' || :V_ART_DEST ||
                          ' no tiene la misma alícuota que el renglón del artículo ' || :V_ART_ORIG || '.';
          SUSPEND;
          EXIT;
        END
      END

      /* Importes del original: el renglón sigue cuadrando con el asiento contable */
      IMPORTE = V_O_IMPORTE;
      TOTAL = V_O_TOTAL;
      NETO = V_O_NETO;
      IVA = V_O_IVA;
      IMPUESTO = V_O_IMPUESTO;
      NO_GRAVADO = V_O_NO_GRAV;
      EXENTO = V_O_EXENTO;
      PERCEPCION_IVA = V_O_PERC_IVA;
      PERCEPCION_IMPUESTO = V_O_PERC_IMP;
      SUSPEND;
    END
    ELSE
    BEGIN
      /* TOTAL es COMPUTED BY de los montos y no usa IMPORTE: el redondeo del unitario no lo altera */
      V_BASE = NETO + NO_GRAVADO + EXENTO;
      IMPORTE = ROUND(V_BASE / CANTIDAD, 3);
      SUSPEND;
    END
  END
END^

SET TERM ; ^
