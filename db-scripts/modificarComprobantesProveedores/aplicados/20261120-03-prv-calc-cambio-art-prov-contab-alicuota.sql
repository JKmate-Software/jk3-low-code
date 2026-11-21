-- Change: apt-tarea-6892-cambio-art-contabilizado-mantiene-cc | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PRV_CALC_CAMBIO_ART_PROV (misma firma y salidas): si el comprobante está contabilizado,
-- exige que el artículo nuevo tenga el mismo tratamiento impositivo que el original (mismas
-- alícuotas y mismos IVA/IMPUESTO/EXENTO/NO_GRAVADO sobre la base gravable del original) y devuelve
-- los importes del renglón original en lugar de los recalculados. Ver design.md Decisión 2.
-- Requiere: 02. Respaldo: rollback/03-prv-calc-cambio-art-prov-contab-alicuota-rollback.sql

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
    del original y el precio unitario. Si el comprobante está contabilizado, exige el mismo
    tratamiento impositivo que el original y devuelve los importes del original, para que el
    renglón siga cuadrando con el asiento contable (tarea 6892, ajuste). No escribe nada.
  Precondiciones: el lote del renglón tiene el destino cargado por PROC_SET_CAMBIO_ART_RENG_PROV.
  Postcondiciones: con error, una sola fila con MENSAJE_ERROR y el resto en NULL. Si no, una fila
    con MENSAJE_ERROR NULL, TOTAL igual al del original, CANTIDAD la del original y el centro de
    costo efectivo (COD_CENTRO_COSTO / CENTRO_COSTO) que devuelve PRV_CALC_DIV_RENGLON_PROV.
    No contabilizado: IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3) con los importes
    recalculados. Contabilizado: IMPORTE, NETO, IVA, IMPUESTO, NO_GRAVADO, EXENTO y percepciones
    iguales a los del renglón original.
  Mismo tratamiento impositivo: sobre la base gravable del original (TOTAL - NO_GRAVADO - EXENTO -
    percepciones), JKMT_TOTAL_IMP_ART_PROV_INV devuelve para ambos artículos las mismas filas
    (COD_TIPO_ALICUOTA, COD_ALICUOTA) y las mismas sumas de IVA, IMPUESTO, EXENTO y NO_GRAVADO.
    Sin base gravable no se compara.
  Nota: no usa una excepción EX_ porque Firebird 3 no permite leer el texto de una excepción
    atrapada, y los públicos necesitan devolverlo en MENSAJE_ERROR (mismo criterio que la 6854).
  Ultima modificación: 2026-11-20 - contabilizado: misma alícuota e importes del original (tarea
    6892, ajuste)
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
DECLARE VARIABLE V_DIF_ALIC       INTEGER;
DECLARE VARIABLE V_O_S_IVA        NUMERIC(18,2);
DECLARE VARIABLE V_O_S_IMP        NUMERIC(18,2);
DECLARE VARIABLE V_O_S_EXENTO     NUMERIC(18,2);
DECLARE VARIABLE V_O_S_NO_GRAV    NUMERIC(18,2);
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

  SELECT D.COD_ARTICULO, D.CANTIDAD, D.IMPORTE, D.TOTAL, D.NETO, D.IVA, D.IMPUESTO,
         COALESCE(D.NO_GRAVADO, 0), COALESCE(D.EXENTO, 0),
         COALESCE(D.PERCEPCION_IVA, 0), COALESCE(D.PERCEPCION_IMPUESTO, 0)
  FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_ART_ORIG, :CANTIDAD, :V_O_IMPORTE, :V_O_TOTAL, :V_O_NETO, :V_O_IVA, :V_O_IMPUESTO,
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
      /* Contabilizado: mismo tratamiento impositivo que el original sobre su base gravable */
      V_BASE_ORIG = V_O_TOTAL - V_O_NO_GRAV - V_O_EXENTO - V_O_PERC_IVA - V_O_PERC_IMP;
      IF (V_BASE_ORIG > 0) THEN
      BEGIN
        SELECT C.COD_PROVEEDOR, CAST(C.FECHA AS VARCHAR(12))
        FROM COMPROBANTES_PROVEEDORES C
        WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        INTO :V_COD_PROVEEDOR, :V_FECHA;

        SELECT COUNT(*)
        FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_ORIG, :V_BASE_ORIG, :V_COD_PROVEEDOR, :V_FECHA) O
        WHERE NOT EXISTS (
          SELECT 1
          FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_DEST, :V_BASE_ORIG, :V_COD_PROVEEDOR, :V_FECHA) N
          WHERE N.COD_TIPO_ALICUOTA IS NOT DISTINCT FROM O.COD_TIPO_ALICUOTA
            AND N.COD_ALICUOTA IS NOT DISTINCT FROM O.COD_ALICUOTA)
        INTO :V_DIF_ALIC;

        IF (V_DIF_ALIC = 0) THEN
          SELECT COUNT(*)
          FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_DEST, :V_BASE_ORIG, :V_COD_PROVEEDOR, :V_FECHA) N
          WHERE NOT EXISTS (
            SELECT 1
            FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_ORIG, :V_BASE_ORIG, :V_COD_PROVEEDOR, :V_FECHA) O
            WHERE O.COD_TIPO_ALICUOTA IS NOT DISTINCT FROM N.COD_TIPO_ALICUOTA
              AND O.COD_ALICUOTA IS NOT DISTINCT FROM N.COD_ALICUOTA)
          INTO :V_DIF_ALIC;

        SELECT ROUND(COALESCE(SUM(O.IVA), 0), 2), ROUND(COALESCE(SUM(O.IMPUESTO), 0), 2),
               ROUND(COALESCE(SUM(O.EXENTO), 0), 2), ROUND(COALESCE(SUM(O.NO_GRAVADO), 0), 2)
        FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_ORIG, :V_BASE_ORIG, :V_COD_PROVEEDOR, :V_FECHA) O
        INTO :V_O_S_IVA, :V_O_S_IMP, :V_O_S_EXENTO, :V_O_S_NO_GRAV;

        SELECT ROUND(COALESCE(SUM(N.IVA), 0), 2), ROUND(COALESCE(SUM(N.IMPUESTO), 0), 2),
               ROUND(COALESCE(SUM(N.EXENTO), 0), 2), ROUND(COALESCE(SUM(N.NO_GRAVADO), 0), 2)
        FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_DEST, :V_BASE_ORIG, :V_COD_PROVEEDOR, :V_FECHA) N
        INTO :V_N_S_IVA, :V_N_S_IMP, :V_N_S_EXENTO, :V_N_S_NO_GRAV;

        IF (V_DIF_ALIC <> 0 OR V_O_S_IVA <> V_N_S_IVA OR V_O_S_IMP <> V_N_S_IMP
            OR V_O_S_EXENTO <> V_N_S_EXENTO OR V_O_S_NO_GRAV <> V_N_S_NO_GRAV) THEN
        BEGIN
          COD_ARTICULO = NULL; DETALLE = NULL; TOTAL = NULL; NETO = NULL; IVA = NULL; IMPUESTO = NULL;
          NO_GRAVADO = NULL; EXENTO = NULL; PERCEPCION_IVA = NULL; PERCEPCION_IMPUESTO = NULL;
          CANTIDAD = NULL; COD_CENTRO_COSTO = NULL; CENTRO_COSTO = NULL;
          MENSAJE_ERROR = 'El comprobante está contabilizado y el artículo ' || :V_ART_DEST ||
                          ' no tiene la misma alícuota que el artículo ' || :V_ART_ORIG || '.';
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
