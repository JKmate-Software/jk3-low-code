-- Change: apt-tarea-6935-iva-no-computable-cambio-art | Task: 2.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Modifica PRV_CALC_DIV_RENGLON_PROV (misma firma y salidas). En el cambio de artículo
-- (P_MIN_DESTINOS = 1) de un contabilizado cuyo tipo tiene IVA_NO_COMPUTABLE = 1, omite el paso 5a
-- (misma alícuota), que si no rechaza antes de llegar a la rama de PRV_CALC_CAMBIO_ART_PROV (02).
-- La división (P_MIN_DESTINOS = 2) y el resto: sin cambios. Ver design.md D2.
-- Respaldo: rollback/04-prv-calc-div-renglon-prov-iva-no-computable-rollback.sql
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_CALC_DIV_RENGLON_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER,
    P_MIN_DESTINOS SMALLINT
)
RETURNS (
    NRO_RENGLON INTEGER,
    COD_ARTICULO VARCHAR(50),
    DETALLE VARCHAR(100),
    TOTAL NUMERIC(18, 3),
    NETO NUMERIC(18, 3),
    IVA NUMERIC(18, 3),
    IMPUESTO NUMERIC(18, 3),
    NO_GRAVADO NUMERIC(18, 3),
    EXENTO NUMERIC(18, 3),
    PERCEPCION_IVA NUMERIC(18, 3),
    PERCEPCION_IMPUESTO NUMERIC(18, 3),
    IMPORTE NUMERIC(18, 3),
    MENSAJE_ERROR VARCHAR(500),
    COD_CENTRO_COSTO INTEGER,
    CENTRO_COSTO VARCHAR(50)
)
AS
/*
  Nombre: PRV_CALC_DIV_RENGLON_PROV
  Descripción: valida y calcula la división de un renglón de artículo de un comprobante de
    proveedor en los artículos destino cargados en el staging SEMI_DET_DIV_RENGLONES_PROV
    (tarea JKmate 6854). Revalida el renglón original con PRV_VAL_RENG_ORIG_DIV_PROV. No escribe
    nada.
  Precondiciones: los destinos del renglón están en SEMI_DET_DIV_RENGLONES_PROV con el mismo
    COD_COMPROBANTE_PROVEEDOR y ORDEN (los carga PROC_SET_SEMI_DIV_RENG_PROV).
  Postcondiciones: si la validación falla, devuelve una sola fila con MENSAJE_ERROR cargado y el
    resto en NULL. Si pasa, una fila por destino, en orden de alta, con MENSAJE_ERROR NULL; la suma
    de TOTAL es igual al TOTAL del renglón original y cada fila cumple
    NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO = TOTAL.
    COD_CENTRO_COSTO es el centro de costo efectivo del destino: el del renglón original si el
    comprobante está contabilizado; si no, el del staging o, si es NULL, el del original.
  Nota: no usa una excepción EX_ porque Firebird 3 no permite leer el texto de una excepción
    atrapada, y los públicos necesitan devolverlo en MENSAJE_ERROR.
  Cálculo (no contabilizado): alícuotas a la FECHA del comprobante (FECHA_IVA es nula en órdenes y
    entradas de compra). Si un destino con base gravable no tiene alícuota de compra para el
    proveedor (y no es exento ni no gravado por su CONDICION_IMPUESTO_VENTA), se rechaza la
    división.
  Cálculo (contabilizado, reclasificación para DIOT que no altera la contabilidad): si el original
    tiene base gravable, cada destino tiene que dar sobre esa base, con JKMT_TOTAL_IMP_ART_PROV_INV,
    el IVA e IMPUESTO grabados en el renglón (diferencia de hasta 0,01) y nada exento ni no
    gravado. IVA, IMPUESTO, NO_GRAVADO, EXENTO y percepciones del original se prorratean por
    TOTAL_i / TOTAL (2 decimales, el último destino recibe el resto) y NETO cierra cada renglón: la
    suma de cada importe de los destinos es la del original. Con un solo destino (cambio de
    artículo) devuelve exactamente los importes del original. Excepción: en el cambio de
    artículo (P_MIN_DESTINOS = 1) de un comprobante cuyo tipo tiene IVA_NO_COMPUTABLE = 1 no se
    exige la misma alícuota: PRV_CALC_CAMBIO_ART_PROV recalcula el renglón (tarea 6935).
  Parámetros: P_MIN_DESTINOS = cantidad mínima de destinos (2 para la división, 1 para el cambio
    de artículo, tarea JKmate 6886). Obligatorio (sin DEFAULT): todos los llamadores lo pasan.
    P_MIN_DESTINOS = 1 identifica el cambio de artículo ante PRV_VAL_RENG_ORIG_DIV_PROV.
  Última modificación: 2026-11-25 - cambio de artículo en un tipo con IVA_NO_COMPUTABLE = 1:
    sin exigir la misma alícuota (apt-tarea-6935-iva-no-computable-cambio-art)
*/
DECLARE VARIABLE V_ERROR             VARCHAR(500);
DECLARE VARIABLE V_COD_PROVEEDOR     INTEGER;
DECLARE VARIABLE V_FECHA             DATE;
DECLARE VARIABLE V_ART_ORIG          VARCHAR(50);
DECLARE VARIABLE V_TOTAL_ORIG        NUMERIC(18,3);
DECLARE VARIABLE V_NO_GRAV_ORIG      NUMERIC(18,3);
DECLARE VARIABLE V_EXENTO_ORIG       NUMERIC(18,3);
DECLARE VARIABLE V_PERC_IVA_ORIG     NUMERIC(18,3);
DECLARE VARIABLE V_PERC_IMP_ORIG     NUMERIC(18,3);
DECLARE VARIABLE V_CC_ORIG           INTEGER;
DECLARE VARIABLE V_CC_DEST           INTEGER;
DECLARE VARIABLE V_CUENTA_ORIG       INTEGER;
DECLARE VARIABLE V_ES_CONTAB         SMALLINT;
DECLARE VARIABLE V_CANT              INTEGER;
DECLARE VARIABLE V_SUMA              NUMERIC(18,3);
DECLARE VARIABLE V_ACUM_NO_GRAV      NUMERIC(18,3);
DECLARE VARIABLE V_ACUM_EXENTO       NUMERIC(18,3);
DECLARE VARIABLE V_ACUM_PERC_IVA     NUMERIC(18,3);
DECLARE VARIABLE V_ACUM_PERC_IMP     NUMERIC(18,3);
DECLARE VARIABLE V_K                 DOUBLE PRECISION;
DECLARE VARIABLE V_BASE              NUMERIC(18,3);
DECLARE VARIABLE V_CALC_IVA          DOUBLE PRECISION;
DECLARE VARIABLE V_CALC_IMP          DOUBLE PRECISION;
DECLARE VARIABLE V_CALC_EXENTO       DOUBLE PRECISION;
DECLARE VARIABLE V_CALC_NO_GRAV      DOUBLE PRECISION;
DECLARE VARIABLE V_CALC_ALICUOTA     INTEGER;
DECLARE VARIABLE V_IVA_ORIG          NUMERIC(18,3);
DECLARE VARIABLE V_IMP_ORIG          NUMERIC(18,3);
DECLARE VARIABLE V_ACUM_IVA          NUMERIC(18,3);
DECLARE VARIABLE V_ACUM_IMP          NUMERIC(18,3);
DECLARE VARIABLE V_BASE_ORIG         NUMERIC(18,3);
DECLARE VARIABLE V_N_S_IVA           NUMERIC(18,2);
DECLARE VARIABLE V_N_S_IMP           NUMERIC(18,2);
DECLARE VARIABLE V_N_S_EXENTO        NUMERIC(18,2);
DECLARE VARIABLE V_N_S_NO_GRAV       NUMERIC(18,2);
DECLARE VARIABLE V_NO_COMPUTABLE     SMALLINT;
BEGIN
  MENSAJE_ERROR = NULL;

  /* 1-2. Renglón original y dependencias (P_MIN_DESTINOS = 1: cambio de artículo) */
  SELECT FIRST 1 V.MENSAJE_ERROR
  FROM PRV_VAL_RENG_ORIG_DIV_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN,
                                  IIF(:P_MIN_DESTINOS = 1, 1, 0)) V
  INTO :V_ERROR;
  IF (V_ERROR IS NOT NULL) THEN
  BEGIN
    MENSAJE_ERROR = V_ERROR;
    SUSPEND;
    EXIT;
  END

  SELECT C.COD_PROVEEDOR, C.FECHA
  FROM COMPROBANTES_PROVEEDORES C
  WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
  INTO :V_COD_PROVEEDOR, :V_FECHA;

  SELECT D.COD_ARTICULO, D.TOTAL,
         COALESCE(D.NO_GRAVADO, 0), COALESCE(D.EXENTO, 0),
         COALESCE(D.PERCEPCION_IVA, 0), COALESCE(D.PERCEPCION_IMPUESTO, 0),
         D.COD_CENTRO_COSTO, COALESCE(D.IVA, 0), COALESCE(D.IMPUESTO, 0)
  FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_ART_ORIG, :V_TOTAL_ORIG,
       :V_NO_GRAV_ORIG, :V_EXENTO_ORIG,
       :V_PERC_IVA_ORIG, :V_PERC_IMP_ORIG,
       :V_CC_ORIG, :V_IVA_ORIG, :V_IMP_ORIG;

  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;

  /* 3. Destinos del staging: cantidad y totales */
  V_CANT = 0;
  V_SUMA = 0;
  FOR SELECT S.COD_ARTICULO, S.TOTAL
      FROM SEMI_DET_DIV_RENGLONES_PROV S
      WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        AND S.ORDEN = :P_ORDEN
      INTO :COD_ARTICULO, :TOTAL
  DO
  BEGIN
    IF (COALESCE(TOTAL, 0) <= 0) THEN
    BEGIN
      MENSAJE_ERROR = 'El total del artículo ' || :COD_ARTICULO || ' debe ser mayor a 0.';
      SUSPEND;
      EXIT;
    END
    V_CANT = V_CANT + 1;
    V_SUMA = V_SUMA + TOTAL;
  END
  COD_ARTICULO = NULL;
  TOTAL = NULL;

  IF (V_CANT < COALESCE(P_MIN_DESTINOS, 2)) THEN
  BEGIN
    IF (COALESCE(P_MIN_DESTINOS, 2) = 1) THEN
      MENSAJE_ERROR = 'Debe elegir el artículo nuevo.';
    ELSE
      MENSAJE_ERROR = 'Para dividir el renglón se necesitan al menos 2 artículos.';
    SUSPEND;
    EXIT;
  END
  /* 4. La suma tiene que coincidir con el original */
  IF (V_SUMA <> V_TOTAL_ORIG) THEN
  BEGIN
    MENSAJE_ERROR = 'La suma de los totales (' || CAST(CAST(V_SUMA AS NUMERIC(18,2)) AS VARCHAR(30)) ||
                    ') no coincide con el total del renglón (' || CAST(CAST(V_TOTAL_ORIG AS NUMERIC(18,2)) AS VARCHAR(30)) ||
                    '). Diferencia: ' || CAST(CAST(V_TOTAL_ORIG - V_SUMA AS NUMERIC(18,2)) AS VARCHAR(30)) || '.';
    SUSPEND;
    EXIT;
  END

  /* 5. Misma cuenta de compra solo si el comprobante está contabilizado (tarea 6892) */
  IF (V_ES_CONTAB = 1) THEN
  BEGIN
    SELECT A.COD_CUENTA_COMPRA FROM ARTICULOS A WHERE A.COD_ARTICULO = :V_ART_ORIG INTO :V_CUENTA_ORIG;
    SELECT FIRST 1 S.COD_ARTICULO
    FROM SEMI_DET_DIV_RENGLONES_PROV S
    INNER JOIN ARTICULOS A ON A.COD_ARTICULO = S.COD_ARTICULO
    WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
      AND S.ORDEN = :P_ORDEN
      AND A.COD_CUENTA_COMPRA IS DISTINCT FROM :V_CUENTA_ORIG
    ORDER BY S.COD_SEMI_DET_DIV_RENGLON_PROV
    INTO :COD_ARTICULO;
    IF (COD_ARTICULO IS NOT NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'El comprobante está contabilizado y el artículo ' || :COD_ARTICULO ||
                      ' no tiene la misma cuenta de compra que el artículo ' || :V_ART_ORIG || '.';
      SUSPEND;
      EXIT;
    END
  END

  V_BASE_ORIG = V_TOTAL_ORIG - V_NO_GRAV_ORIG - V_EXENTO_ORIG - V_PERC_IVA_ORIG - V_PERC_IMP_ORIG;

  /* 5a. Contabilizado: misma alícuota que lo grabado en el renglón original. Sobre la base
     gravable del original, cada destino tiene que dar el mismo IVA e IMPUESTO (hasta 0,01) y nada
     exento ni no gravado. Misma regla y mensaje que PRV_CALC_CAMBIO_ART_PROV (6892). Se omite en
     el cambio de artículo (P_MIN_DESTINOS = 1) de un tipo con IVA_NO_COMPUTABLE = 1: el asiento
     netea el IVA en la cuenta de compra y PRV_CALC_CAMBIO_ART_PROV recalcula el renglón (6935). */
  V_NO_COMPUTABLE = 0;
  IF (V_ES_CONTAB = 1 AND P_MIN_DESTINOS = 1) THEN
    SELECT COALESCE(T.IVA_NO_COMPUTABLE, 0)
    FROM COMPROBANTES_PROVEEDORES C
    INNER JOIN TIPOS_COMPROBANTES T ON T.COD_TIPO_COMPROBANTE = C.COD_TIPO_COMPROBANTE
    WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    INTO :V_NO_COMPUTABLE;

  IF (V_ES_CONTAB = 1 AND V_BASE_ORIG > 0 AND V_NO_COMPUTABLE = 0) THEN
  BEGIN
    FOR SELECT S.COD_ARTICULO
        FROM SEMI_DET_DIV_RENGLONES_PROV S
        WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
          AND S.ORDEN = :P_ORDEN
        ORDER BY S.COD_SEMI_DET_DIV_RENGLON_PROV
        INTO :COD_ARTICULO
    DO
    BEGIN
      SELECT ROUND(COALESCE(SUM(N.IVA), 0), 2), ROUND(COALESCE(SUM(N.IMPUESTO), 0), 2),
             ROUND(COALESCE(SUM(N.EXENTO), 0), 2), ROUND(COALESCE(SUM(N.NO_GRAVADO), 0), 2)
      FROM JKMT_TOTAL_IMP_ART_PROV_INV(:COD_ARTICULO, :V_BASE_ORIG, :V_COD_PROVEEDOR,
                                       CAST(:V_FECHA AS VARCHAR(12))) N
      INTO :V_N_S_IVA, :V_N_S_IMP, :V_N_S_EXENTO, :V_N_S_NO_GRAV;

      IF (ABS(V_N_S_IVA - V_IVA_ORIG) > 0.01 OR ABS(V_N_S_IMP - V_IMP_ORIG) > 0.01
          OR V_N_S_EXENTO <> 0 OR V_N_S_NO_GRAV <> 0) THEN
      BEGIN
        MENSAJE_ERROR = 'El comprobante está contabilizado y el artículo ' || :COD_ARTICULO ||
                        ' no tiene la misma alícuota que el renglón del artículo ' || :V_ART_ORIG || '.';
        COD_ARTICULO = NULL;
        SUSPEND;
        EXIT;
      END
    END
    COD_ARTICULO = NULL;
  END

  /* 5b. No contabilizado: alícuota de compra de cada destino, antes de devolver ninguna fila.
     Solo si el original tiene base gravable: si todo es no gravado, exento o percepción, no se
     calcula impuesto. Un destino sin alícuota para el proveedor (y que no sea exento ni no gravado
     por su CONDICION_IMPUESTO_VENTA) se rechaza. */
  IF (V_ES_CONTAB = 0 AND V_BASE_ORIG > 0) THEN
  BEGIN
    FOR SELECT S.COD_ARTICULO, S.TOTAL
        FROM SEMI_DET_DIV_RENGLONES_PROV S
        WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
          AND S.ORDEN = :P_ORDEN
        ORDER BY S.COD_SEMI_DET_DIV_RENGLON_PROV
        INTO :COD_ARTICULO, :TOTAL
    DO
    BEGIN
      V_CALC_EXENTO = NULL; V_CALC_NO_GRAV = NULL; V_CALC_ALICUOTA = NULL;
      SELECT FIRST 1 I.EXENTO, I.NO_GRAVADO, I.COD_ALICUOTA
      FROM JKMT_TOTAL_IMP_ART_PROV_INV(:COD_ARTICULO, :TOTAL, :V_COD_PROVEEDOR,
                                       CAST(:V_FECHA AS VARCHAR(12))) I
      INTO :V_CALC_EXENTO, :V_CALC_NO_GRAV, :V_CALC_ALICUOTA;
      IF (V_CALC_ALICUOTA IS NULL AND COALESCE(V_CALC_EXENTO, 0) = 0
          AND COALESCE(V_CALC_NO_GRAV, 0) = 0) THEN
      BEGIN
        TOTAL = NULL;
        MENSAJE_ERROR = 'El artículo ' || :COD_ARTICULO ||
                        ' no tiene alícuota de compra configurada para el proveedor del comprobante.';
        SUSPEND;
        EXIT;
      END
    END
    COD_ARTICULO = NULL;
    TOTAL = NULL;
  END

  /* 6. Cálculo por destino, en orden de alta */
  NRO_RENGLON = 0;
  V_ACUM_NO_GRAV = 0; V_ACUM_EXENTO = 0; V_ACUM_PERC_IVA = 0; V_ACUM_PERC_IMP = 0;
  V_ACUM_IVA = 0; V_ACUM_IMP = 0;
  FOR SELECT S.COD_ARTICULO, S.TOTAL, A.DESCRIPCION, S.COD_CENTRO_COSTO
      FROM SEMI_DET_DIV_RENGLONES_PROV S
      INNER JOIN ARTICULOS A ON A.COD_ARTICULO = S.COD_ARTICULO
      WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        AND S.ORDEN = :P_ORDEN
      ORDER BY S.COD_SEMI_DET_DIV_RENGLON_PROV
      INTO :COD_ARTICULO, :TOTAL, :DETALLE, :V_CC_DEST
  DO
  BEGIN
    NRO_RENGLON = NRO_RENGLON + 1;

    /* 6a. Conceptos no gravados y percepciones (y, si está contabilizado, IVA e IMPUESTO):
       proporcionales, el último absorbe el resto */
    IF (NRO_RENGLON = V_CANT) THEN
    BEGIN
      NO_GRAVADO = V_NO_GRAV_ORIG - V_ACUM_NO_GRAV;
      EXENTO = V_EXENTO_ORIG - V_ACUM_EXENTO;
      PERCEPCION_IVA = V_PERC_IVA_ORIG - V_ACUM_PERC_IVA;
      PERCEPCION_IMPUESTO = V_PERC_IMP_ORIG - V_ACUM_PERC_IMP;
      IVA = V_IVA_ORIG - V_ACUM_IVA;
      IMPUESTO = V_IMP_ORIG - V_ACUM_IMP;
    END
    ELSE
    BEGIN
      V_K = CAST(TOTAL AS DOUBLE PRECISION) / CAST(V_TOTAL_ORIG AS DOUBLE PRECISION);
      NO_GRAVADO = ROUND(V_NO_GRAV_ORIG * V_K, 2);
      EXENTO = ROUND(V_EXENTO_ORIG * V_K, 2);
      PERCEPCION_IVA = ROUND(V_PERC_IVA_ORIG * V_K, 2);
      PERCEPCION_IMPUESTO = ROUND(V_PERC_IMP_ORIG * V_K, 2);
      IVA = ROUND(V_IVA_ORIG * V_K, 2);
      IMPUESTO = ROUND(V_IMP_ORIG * V_K, 2);
    END
    V_ACUM_NO_GRAV = V_ACUM_NO_GRAV + NO_GRAVADO;
    V_ACUM_EXENTO = V_ACUM_EXENTO + EXENTO;
    V_ACUM_PERC_IVA = V_ACUM_PERC_IVA + PERCEPCION_IVA;
    V_ACUM_PERC_IMP = V_ACUM_PERC_IMP + PERCEPCION_IMPUESTO;
    V_ACUM_IVA = V_ACUM_IVA + IVA;
    V_ACUM_IMP = V_ACUM_IMP + IMPUESTO;

    /* 6b. No contabilizado: base gravable e impuestos con la alícuota de compra del artículo para
       el proveedor (el IVA e IMPUESTO prorrateados en 6a se descartan). Contabilizado: quedan los
       prorrateados. */
    V_BASE = TOTAL - NO_GRAVADO - EXENTO - PERCEPCION_IVA - PERCEPCION_IMPUESTO;
    IF (V_ES_CONTAB = 0) THEN
    BEGIN
      IVA = 0; IMPUESTO = 0;
    END
    IF (V_ES_CONTAB = 0 AND V_BASE > 0) THEN
    BEGIN
      V_CALC_IVA = NULL; V_CALC_IMP = NULL; V_CALC_EXENTO = NULL; V_CALC_NO_GRAV = NULL;
      SELECT FIRST 1 I.IVA, I.IMPUESTO, I.EXENTO, I.NO_GRAVADO
      FROM JKMT_TOTAL_IMP_ART_PROV_INV(:COD_ARTICULO, :V_BASE, :V_COD_PROVEEDOR,
                                       CAST(:V_FECHA AS VARCHAR(12))) I
      INTO :V_CALC_IVA, :V_CALC_IMP, :V_CALC_EXENTO, :V_CALC_NO_GRAV;


      IF (COALESCE(V_CALC_EXENTO, 0) <> 0) THEN
        EXENTO = EXENTO + V_BASE;
      ELSE IF (COALESCE(V_CALC_NO_GRAV, 0) <> 0) THEN
        NO_GRAVADO = NO_GRAVADO + V_BASE;
      ELSE
      BEGIN
        IVA = ROUND(COALESCE(V_CALC_IVA, 0), 2);
        IMPUESTO = ROUND(COALESCE(V_CALC_IMP, 0), 2);
      END
    END

    /* 6c. El neto absorbe el redondeo: el renglón cierra exacto contra su total */
    NETO = TOTAL - NO_GRAVADO - EXENTO - IVA - IMPUESTO - PERCEPCION_IVA - PERCEPCION_IMPUESTO;
    IMPORTE = NETO + NO_GRAVADO + EXENTO;

    /* 6d. Centro de costo efectivo (tarea 6892): contabilizado = el del original */
    IF (V_ES_CONTAB = 1) THEN
      COD_CENTRO_COSTO = V_CC_ORIG;
    ELSE
      COD_CENTRO_COSTO = COALESCE(V_CC_DEST, V_CC_ORIG);
    CENTRO_COSTO = NULL;
    SELECT CC.DESCRIPCION FROM CENTROS_COSTOS CC
    WHERE CC.COD_CENTRO_COSTO = :COD_CENTRO_COSTO
    INTO :CENTRO_COSTO;

    MENSAJE_ERROR = NULL;
    SUSPEND;
  END
END^

SET TERM ; ^
