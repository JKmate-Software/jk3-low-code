-- Change: fl-emision-chequera-tipo-monto-dominio | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-02
-- Change: fl-emision-chequera-tipo-monto-dominio | Task: 2.2 | Destino: DESARROLLO
-- Modifica PROC_INS_SEMI_FILTRO_COMP_VENC: valida TIPO_MONTO_PUNITORIO / TIPO_MONTO_DESCUENTO contra el dominio
-- TIPO_MONTO de DOMINIOS (PROC_GET_DOMINIO) en vez de IN ('Importe', 'Porcentaje') fijo. Misma firma.
-- Rollback: rollback/02-proc-ins-semi-filtro-comp-venc-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_SEMI_FILTRO_COMP_VENC (
  P_GENERADOR INTEGER,
  P_FILAS BLOB SUB_TYPE 1
)
RETURNS (
  GENERADOR INTEGER,
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_INS_SEMI_FILTRO_COMP_VENC
  Descripcion: Graba un lote de vencimientos de chequera en SEMI_FILTRO_COMPROBANTES_VENC.
               P_FILAS: una fila por vencimiento separada por '|', campos separados por ';' en el orden
               FECHA_HASTA (AAAA-MM-DD);PUNITORIO;TIPO_MONTO_PUNITORIO;DESCUENTO;TIPO_MONTO_DESCUENTO,
               decimales con punto. Monto vacio = 0, tipo vacio = 'Importe'.
               P_GENERADOR NULL abre un lote nuevo (GEN_SEMI_FILTRO_COMP_VENC); con valor, agrega a ese lote.
               Primero valida todas las filas y, ante el primer error, devuelve RESULTADO = 0 sin grabar nada.
               Los tipos de monto se validan contra el dominio TIPO_MONTO (PROC_GET_DOMINIO); tipo vacio toma
               'Importe', el default del dominio Firebird T_TIPO_MONTO.
               Los errores de la base (fecha o numero mal formado) no se capturan: se propagan al llamador.
  Ultima modificacion: 2026-12-02 (validacion de tipos contra DOMINIOS)
*/
DECLARE VARIABLE V_PASADA SMALLINT;
DECLARE VARIABLE V_FILA VARCHAR(500);
DECLARE VARIABLE V_CAMPO VARCHAR(100);
DECLARE VARIABLE V_NRO INTEGER;
DECLARE VARIABLE V_NRO_CAMPO INTEGER;
DECLARE VARIABLE V_ORDEN_BASE INTEGER;
DECLARE VARIABLE V_FECHA_TXT VARCHAR(100);
DECLARE VARIABLE V_PUNITORIO_TXT VARCHAR(100);
DECLARE VARIABLE V_TIPO_PUNITORIO VARCHAR(100);
DECLARE VARIABLE V_DESCUENTO_TXT VARCHAR(100);
DECLARE VARIABLE V_TIPO_DESCUENTO VARCHAR(100);
DECLARE VARIABLE V_FECHA DATE;
DECLARE VARIABLE V_FECHA_ANT DATE;
DECLARE VARIABLE V_PUNITORIO NUMERIC(15,3);
DECLARE VARIABLE V_DESCUENTO NUMERIC(15,3);
BEGIN
  GENERADOR = :P_GENERADOR;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  V_PASADA = 1;
  WHILE (V_PASADA <= 2) DO
  BEGIN
    V_NRO = 0;
    V_FECHA_ANT = NULL;

    FOR
      SELECT CAST(S.PART AS VARCHAR(500))
      FROM SPLIT_STRING2(:P_FILAS, '|') S
      INTO :V_FILA
    DO
    BEGIN
      IF (TRIM(COALESCE(:V_FILA, '')) <> '') THEN
      BEGIN
        V_NRO = V_NRO + 1;
        V_NRO_CAMPO = 0;
        V_FECHA_TXT = '';
        V_PUNITORIO_TXT = '';
        V_TIPO_PUNITORIO = '';
        V_DESCUENTO_TXT = '';
        V_TIPO_DESCUENTO = '';

        FOR
          SELECT CAST(C.PART AS VARCHAR(100))
          FROM SPLIT_STRING2(:V_FILA, ';') C
          INTO :V_CAMPO
        DO
        BEGIN
          V_NRO_CAMPO = V_NRO_CAMPO + 1;
          IF (V_NRO_CAMPO = 1) THEN V_FECHA_TXT = TRIM(COALESCE(:V_CAMPO, ''));
          IF (V_NRO_CAMPO = 2) THEN V_PUNITORIO_TXT = TRIM(COALESCE(:V_CAMPO, ''));
          IF (V_NRO_CAMPO = 3) THEN V_TIPO_PUNITORIO = TRIM(COALESCE(:V_CAMPO, ''));
          IF (V_NRO_CAMPO = 4) THEN V_DESCUENTO_TXT = TRIM(COALESCE(:V_CAMPO, ''));
          IF (V_NRO_CAMPO = 5) THEN V_TIPO_DESCUENTO = TRIM(COALESCE(:V_CAMPO, ''));
        END

        IF (V_FECHA_TXT = '') THEN
          V_FECHA = NULL;
        ELSE
          V_FECHA = CAST(:V_FECHA_TXT AS DATE);

        IF (V_PUNITORIO_TXT = '') THEN
          V_PUNITORIO = 0;
        ELSE
          V_PUNITORIO = CAST(:V_PUNITORIO_TXT AS NUMERIC(15,3));

        IF (V_DESCUENTO_TXT = '') THEN
          V_DESCUENTO = 0;
        ELSE
          V_DESCUENTO = CAST(:V_DESCUENTO_TXT AS NUMERIC(15,3));

        IF (V_TIPO_PUNITORIO = '') THEN V_TIPO_PUNITORIO = 'Importe';
        IF (V_TIPO_DESCUENTO = '') THEN V_TIPO_DESCUENTO = 'Importe';

        IF (V_PASADA = 1) THEN
        BEGIN
          IF (V_FECHA IS NULL) THEN
            MENSAJE_ERROR = 'El vencimiento N° ' || V_NRO || ' no tiene fecha.';
          ELSE IF (NOT EXISTS (SELECT 1 FROM PROC_GET_DOMINIO('TIPO_MONTO') D WHERE D.CADENA = :V_TIPO_PUNITORIO)
                   OR NOT EXISTS (SELECT 1 FROM PROC_GET_DOMINIO('TIPO_MONTO') D WHERE D.CADENA = :V_TIPO_DESCUENTO)) THEN
            MENSAJE_ERROR = 'El vencimiento N° ' || V_NRO || ' tiene un tipo de monto inválido.';
          ELSE IF (V_PUNITORIO < 0) THEN
            MENSAJE_ERROR = 'El vencimiento N° ' || V_NRO || ' tiene un punitorio negativo.';
          ELSE IF (V_DESCUENTO < 0) THEN
            MENSAJE_ERROR = 'El vencimiento N° ' || V_NRO || ' tiene un descuento negativo.';
          ELSE IF (V_TIPO_DESCUENTO = 'Porcentaje' AND V_DESCUENTO > 100) THEN
            MENSAJE_ERROR = 'El vencimiento N° ' || V_NRO || ' tiene un descuento mayor al 100 %.';
          ELSE IF (V_FECHA_ANT IS NOT NULL AND V_FECHA <= V_FECHA_ANT) THEN
            MENSAJE_ERROR = 'Las fechas de los vencimientos deben ser crecientes: el vencimiento N° ' || V_NRO
                            || ' tiene una fecha anterior o igual a la del N° ' || (V_NRO - 1) || '.';

          IF (MENSAJE_ERROR IS NOT NULL) THEN
          BEGIN
            RESULTADO = 0;
            SUSPEND;
            EXIT;
          END

          V_FECHA_ANT = V_FECHA;
        END
        ELSE
        BEGIN
          INSERT INTO SEMI_FILTRO_COMPROBANTES_VENC (GENERADOR, FECHA_HASTA, PUNITORIO, TIPO_MONTO_PUNITORIO,
            DESCUENTO, TIPO_MONTO_DESCUENTO, ORDEN)
          VALUES (:GENERADOR, :V_FECHA, :V_PUNITORIO, :V_TIPO_PUNITORIO,
            :V_DESCUENTO, :V_TIPO_DESCUENTO, :V_ORDEN_BASE + :V_NRO);
        END
      END
    END

    IF (V_PASADA = 1) THEN
    BEGIN
      IF (V_NRO = 0) THEN
      BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Debe cargar al menos un vencimiento en la solapa Vencimientos.';
        SUSPEND;
        EXIT;
      END

      IF (GENERADOR IS NULL) THEN
      BEGIN
        GENERADOR = GEN_ID(GEN_SEMI_FILTRO_COMP_VENC, 1);
        V_ORDEN_BASE = 0;
      END
      ELSE
      BEGIN
        SELECT COALESCE(MAX(S.ORDEN), 0)
        FROM SEMI_FILTRO_COMPROBANTES_VENC S
        WHERE S.GENERADOR = :GENERADOR
        INTO :V_ORDEN_BASE;
      END
    END

    V_PASADA = V_PASADA + 1;
  END

  SUSPEND;
END^

SET TERM ; ^
