-- Change: apt-tarea-6935-iva-no-computable-cambio-art | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
-- Modifica PRV_CALC_CAMBIO_ART_PROV (misma firma). En un comprobante contabilizado cuyo tipo tiene
-- IVA_NO_COMPUTABLE = 1 no exige la misma alícuota: recalcula el renglón con el artículo nuevo
-- (PRV_ALI_CAMBIO_ART_PROV) sobre TOTAL - percepciones y devuelve TIPO_RECLASIF 3. Rechaza
-- IMPUESTO/percepciones del artículo nuevo o IMPUESTO del original. Resto: sin cambios.
-- Ver design.md D2. Requiere: 01.
-- Respaldo: rollback/02-prv-calc-cambio-art-prov-iva-no-computable-rollback.sql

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
    CENTRO_COSTO VARCHAR(50),
    TIPO_RECLASIF SMALLINT
)
AS
/*
  Nombre: PRV_CALC_CAMBIO_ART_PROV
  Descripción: valida y calcula el cambio de artículo de un renglón de un comprobante de proveedor
    (tarea JKmate 6886) con el único destino cargado en SEMI_DET_DIV_RENGLONES_PROV. Reusa el
    cálculo de la división (PRV_CALC_DIV_RENGLON_PROV con P_MIN_DESTINOS = 1) y agrega la cantidad
    del original y el precio unitario. Si el comprobante está contabilizado, exige que el artículo
    nuevo dé los mismos impuestos que tiene grabados el renglón original y devuelve los importes del
    original, para que el renglón siga cuadrando con el asiento contable (tarea 6892, ajuste),
    salvo el par Exento <-> IVA 0% (tarea 6935), que reclasifica el monto entre EXENTO y NETO.
    Si el tipo del comprobante tiene IVA_NO_COMPUTABLE = 1 (el asiento netea el IVA del renglón en
    la cuenta de compra), no exige la misma alícuota y recalcula el renglón con el artículo nuevo
    (tarea 6935, IVA no computable).
    No escribe nada.
  Precondiciones: el lote del renglón tiene el destino cargado por PROC_SET_CAMBIO_ART_RENG_PROV.
  Postcondiciones: con error, una sola fila con MENSAJE_ERROR y el resto en NULL (TIPO_RECLASIF 0).
    Si no, una fila con MENSAJE_ERROR NULL, TOTAL igual al del original, CANTIDAD la del original y
    el centro de costo efectivo (COD_CENTRO_COSTO / CENTRO_COSTO) que devuelve
    PRV_CALC_DIV_RENGLON_PROV.
    No contabilizado: IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3) con los importes
    recalculados; TIPO_RECLASIF 0.
    Contabilizado, par Exento <-> IVA 0%: IMPORTE y TOTAL del original, IVA, IMPUESTO, NO_GRAVADO y
    percepciones 0, y TOTAL en NETO (TIPO_RECLASIF 1, destino 0%) o en EXENTO (TIPO_RECLASIF 2,
    destino exento).
    Contabilizado, tipo IVA no computable, con BASE = TOTAL - percepciones > 0: TOTAL y
    percepciones del original, IVA = suma del IVA de las filas ES_IVA = 1 de
    PRV_ALI_CAMBIO_ART_PROV, EXENTO y NO_GRAVADO = sus sumas, IMPUESTO 0,
    NETO = BASE - IVA - EXENTO - NO_GRAVADO, IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) /
    CANTIDAD, 3) y TIPO_RECLASIF 3. Error si el original tiene IMPUESTO, si el artículo nuevo da
    IMPUESTO o percepciones, o si no da ninguna alícuota ni exento/no gravado. Con BASE <= 0,
    importes del original y TIPO_RECLASIF 0.
    Contabilizado, resto: IMPORTE, NETO, IVA, IMPUESTO, NO_GRAVADO, EXENTO y percepciones iguales a
    los del renglón original; TIPO_RECLASIF 0.
  Par Exento <-> IVA 0% (contabilizado): el renglón no tiene IVA, IMPUESTO, NO_GRAVADO ni
    percepciones, tiene TOTAL > 0 y no tiene filas de DET_COMPROBANTES_PROV_ALICUOTAS distintas de
    la 102. Con JKMT_TOTAL_IMP_ART_PROV_INV del artículo nuevo sobre el TOTAL:
    - hacia 0%: el renglón es todo EXENTO y el artículo nuevo da una única alícuota, la 102, sin
      IVA, IMPUESTO, EXENTO ni NO_GRAVADO;
    - hacia exento: el renglón es todo NETO, tiene fila de alícuota 102 o su artículo tiene
      alícuota de compra 102 para el proveedor (un Gravado sin alícuota no es 0%), y el artículo
      nuevo da todo exento (diferencia de hasta 0,01).
    La misma COD_CUENTA_COMPRA la sigue validando PRV_CALC_DIV_RENGLON_PROV.
  Misma alícuota (contabilizado, fuera del par): sobre la base gravable del renglón original
    (TOTAL - NO_GRAVADO - EXENTO - percepciones), JKMT_TOTAL_IMP_ART_PROV_INV del artículo nuevo
    devuelve IVA e IMPUESTO iguales a los grabados en el renglón (diferencia de hasta 0,01 por
    redondeo) y nada exento ni no gravado. Se compara contra lo grabado, no contra la configuración
    actual del artículo original, que puede haber cambiado. Sin base gravable no se compara.
  Nota: no usa una excepción EX_ porque Firebird 3 no permite leer el texto de una excepción
    atrapada, y los públicos necesitan devolverlo en MENSAJE_ERROR (mismo criterio que la 6854).
  Última modificación: 2026-11-24 - contabilizado de tipo IVA no computable: recálculo con el
    artículo nuevo y TIPO_RECLASIF 3 (tarea 6935)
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
DECLARE VARIABLE V_N_CANT_ALI     INTEGER;
DECLARE VARIABLE V_N_ALI          INTEGER;
DECLARE VARIABLE V_OTRAS_ALI      INTEGER;
DECLARE VARIABLE V_TIENE_102      SMALLINT;
DECLARE VARIABLE V_NO_COMPUTABLE  SMALLINT;
DECLARE VARIABLE V_BASE_NC        NUMERIC(18,3);
DECLARE VARIABLE V_N_S_PERC       NUMERIC(18,2);
BEGIN
  MENSAJE_ERROR = NULL;
  TIPO_RECLASIF = 0;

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
      SELECT C.COD_PROVEEDOR, CAST(C.FECHA AS VARCHAR(12))
      FROM COMPROBANTES_PROVEEDORES C
      WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
      INTO :V_COD_PROVEEDOR, :V_FECHA;

      SELECT COALESCE(T.IVA_NO_COMPUTABLE, 0)
      FROM COMPROBANTES_PROVEEDORES C
      INNER JOIN TIPOS_COMPROBANTES T ON T.COD_TIPO_COMPROBANTE = C.COD_TIPO_COMPROBANTE
      WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
      INTO :V_NO_COMPUTABLE;

      /* Tipo con IVA no computable (tarea 6935): el asiento netea el IVA del renglón en la cuenta
         de compra, así que con la misma cuenta (ya validada) y el mismo TOTAL - percepciones el
         asiento no cambia. Se recalcula el renglón con el artículo nuevo. */
      IF (V_NO_COMPUTABLE = 1) THEN
      BEGIN
        V_BASE_NC = V_O_TOTAL - V_O_PERC_IVA - V_O_PERC_IMP;

        IF (V_BASE_NC > 0) THEN
        BEGIN
          SELECT COALESCE(SUM(IIF(A.ES_IVA = 1, A.IVA, 0)), 0), COALESCE(SUM(A.IMPUESTO), 0),
                 ROUND(COALESCE(SUM(A.EXENTO), 0), 2), ROUND(COALESCE(SUM(A.NO_GRAVADO), 0), 2),
                 COALESCE(SUM(A.PERCEPCION), 0), COUNT(A.COD_ALICUOTA)
          FROM PRV_ALI_CAMBIO_ART_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN) A
          INTO :V_N_S_IVA, :V_N_S_IMP, :V_N_S_EXENTO, :V_N_S_NO_GRAV,
               :V_N_S_PERC, :V_N_CANT_ALI;

          IF (V_O_IMPUESTO <> 0 OR V_N_S_IMP <> 0 OR V_N_S_PERC <> 0) THEN
            MENSAJE_ERROR = 'El comprobante está contabilizado y el artículo ' || :V_ART_DEST ||
                            ' tiene impuestos o percepciones que cambiarían el asiento contable.';
          ELSE IF (V_N_CANT_ALI = 0 AND V_N_S_EXENTO = 0 AND V_N_S_NO_GRAV = 0) THEN
            MENSAJE_ERROR = 'El artículo ' || :V_ART_DEST ||
                            ' no tiene alícuota de compra configurada para el proveedor del comprobante.';

          IF (MENSAJE_ERROR IS NOT NULL) THEN
          BEGIN
            COD_ARTICULO = NULL; DETALLE = NULL; TOTAL = NULL; NETO = NULL; IVA = NULL; IMPUESTO = NULL;
            NO_GRAVADO = NULL; EXENTO = NULL; PERCEPCION_IVA = NULL; PERCEPCION_IMPUESTO = NULL;
            CANTIDAD = NULL; COD_CENTRO_COSTO = NULL; CENTRO_COSTO = NULL;
            SUSPEND;
            EXIT;
          END

          /* Mismo TOTAL y percepciones; la base se reparte según el artículo nuevo y el neto
             absorbe el redondeo */
          TOTAL = V_O_TOTAL;
          PERCEPCION_IVA = V_O_PERC_IVA;
          PERCEPCION_IMPUESTO = V_O_PERC_IMP;
          IVA = V_N_S_IVA;
          IMPUESTO = 0;
          EXENTO = V_N_S_EXENTO;
          NO_GRAVADO = V_N_S_NO_GRAV;
          NETO = V_BASE_NC - IVA - EXENTO - NO_GRAVADO;
          IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3);
          TIPO_RECLASIF = 3;
          SUSPEND;
          EXIT;
        END

        /* Renglón todo percepción: no hay base que repartir, importes del original */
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
        EXIT;
      END

      /* Par Exento <-> IVA 0% (tarea 6935): no cambia el asiento (la línea del renglón imputa
         NETO + NO_GRAVADO + EXENTO a la cuenta de compra), solo la clasificación para la DIOT */
      IF (V_O_IVA = 0 AND V_O_IMPUESTO = 0 AND V_O_NO_GRAV = 0 AND V_O_PERC_IVA = 0
          AND V_O_PERC_IMP = 0 AND V_O_TOTAL > 0) THEN
      BEGIN
        SELECT COUNT(*)
        FROM DET_COMPROBANTES_PROV_ALICUOTAS A
        WHERE A.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
          AND A.ORDEN_DETALLE = :P_ORDEN
          AND A.COD_ALICUOTA <> 102
        INTO :V_OTRAS_ALI;

        IF (V_OTRAS_ALI = 0) THEN
        BEGIN
          SELECT ROUND(COALESCE(SUM(N.IVA), 0), 2), ROUND(COALESCE(SUM(N.IMPUESTO), 0), 2),
                 ROUND(COALESCE(SUM(N.EXENTO), 0), 2), ROUND(COALESCE(SUM(N.NO_GRAVADO), 0), 2),
                 COUNT(N.COD_ALICUOTA), MAX(N.COD_ALICUOTA)
          FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_DEST, :V_O_TOTAL, :V_COD_PROVEEDOR, :V_FECHA) N
          INTO :V_N_S_IVA, :V_N_S_IMP, :V_N_S_EXENTO, :V_N_S_NO_GRAV,
               :V_N_CANT_ALI, :V_N_ALI;

          IF (V_O_EXENTO = V_O_TOTAL AND V_O_NETO = 0
              AND V_N_CANT_ALI = 1 AND V_N_ALI = 102
              AND V_N_S_IVA = 0 AND V_N_S_IMP = 0 AND V_N_S_EXENTO = 0 AND V_N_S_NO_GRAV = 0) THEN
            TIPO_RECLASIF = 1;
          ELSE IF (V_O_NETO = V_O_TOTAL AND V_O_EXENTO = 0
                   AND V_N_CANT_ALI = 0 AND ABS(V_N_S_EXENTO - V_O_TOTAL) <= 0.01
                   AND V_N_S_IVA = 0 AND V_N_S_IMP = 0 AND V_N_S_NO_GRAV = 0) THEN
          BEGIN
            /* El renglón es de IVA 0%: tiene fila de alícuota 102 o su artículo tiene alícuota de
               compra 102 para el proveedor (un Gravado sin alícuota no cuenta) */
            SELECT MAX(1)
            FROM DET_COMPROBANTES_PROV_ALICUOTAS A
            WHERE A.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
              AND A.ORDEN_DETALLE = :P_ORDEN
              AND A.COD_ALICUOTA = 102
            INTO :V_TIENE_102;

            IF (V_TIENE_102 IS NULL) THEN
              SELECT MAX(1)
              FROM PROVEEDORES_TIPOS_ALICUOTAS P
              INNER JOIN ARTICULOS_TIPOS_ALICUOTAS I ON I.COD_TIPO_ALICUOTA = P.COD_TIPO_ALICUOTA
              WHERE I.COD_ARTICULO = :V_ART_ORIG
                AND P.COD_PROVEEDOR = :V_COD_PROVEEDOR
                AND I.COD_ALICUOTA_COMPRA = 102
                AND I.LIQUIDA_AUTOMATICAMENTE = 1
              INTO :V_TIENE_102;

            IF (V_TIENE_102 = 1) THEN
              TIPO_RECLASIF = 2;
          END
        END
      END

      IF (TIPO_RECLASIF > 0) THEN
      BEGIN
        /* Mismo TOTAL e IMPORTE; el monto pasa de EXENTO a NETO (1) o de NETO a EXENTO (2) */
        IMPORTE = V_O_IMPORTE;
        TOTAL = V_O_TOTAL;
        NETO = IIF(TIPO_RECLASIF = 1, V_O_TOTAL, 0);
        EXENTO = IIF(TIPO_RECLASIF = 2, V_O_TOTAL, 0);
        IVA = 0;
        IMPUESTO = 0;
        NO_GRAVADO = 0;
        PERCEPCION_IVA = 0;
        PERCEPCION_IMPUESTO = 0;
        SUSPEND;
      END
      ELSE
      BEGIN
        /* Contabilizado: el artículo nuevo tiene que dar, sobre la base gravable del renglón, los
           mismos impuestos que el renglón tiene grabados (no los de la configuración actual del
           artículo original) */
        V_BASE_ORIG = V_O_TOTAL - V_O_NO_GRAV - V_O_EXENTO - V_O_PERC_IVA - V_O_PERC_IMP;
        IF (V_BASE_ORIG > 0) THEN
        BEGIN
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
