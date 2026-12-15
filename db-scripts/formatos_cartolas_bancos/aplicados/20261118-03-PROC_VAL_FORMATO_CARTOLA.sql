-- Change: dreg-formatos-cartola-abm-entendible | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 03 - PROC_VAL_FORMATO_CARTOLA (nuevo)
-- Change: dreg-formatos-cartola-abm-entendible | Task: 1.4 | Base destino: DESARROLLO
-- Inverso: DROP PROCEDURE PROC_VAL_FORMATO_CARTOLA;
-- Requiere 01 (PROC_LIST_CAMPOS_REF_CARTOLA con la lista vigente de destinos).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_VAL_FORMATO_CARTOLA (
    P_COD_BANCO INTEGER,
    P_CARACTER_SEPARADOR VARCHAR(1),
    P_DETALLE BLOB SUB_TYPE TEXT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_VAL_FORMATO_CARTOLA
  Descripción: Valida un formato de cartola (cabecera + detalle) antes de guardarlo en
    abm/formatos_cartolas_bancos. No escribe nada. Devuelve RESULTADO = 1 si es válido; si no,
    RESULTADO = 0 y en MENSAJE_ERROR todos los problemas, uno por línea (LF), con la fila de cada uno.
    P_DETALLE: una línea por fila de GRILLA_DETALLE (LF), campos separados por "|":
      NUMERO_COLUMNA|CAMPO_REFERENCIA|CAMPO_REFERENCIA_NEGATIVO|SEPARADOR_FECHA|SEPARADOR_DECIMAL|VALOR_DEBE|VALOR_HABER
    Idioma del banco: DEBE = débito/cargo, HABER = crédito/abono. En el caso "importe + columna de
    tipo", PROC_IMPORT_CARTOLA espera el importe en la columna HABER y pasa a débito las filas cuyo
    TIPO_MOVIMIENTO es igual a VALOR_HABER (código de débito).
  Última modificación: 2026-11-18 dreg - change dreg-formatos-cartola-abm-entendible: creación.
*/
DECLARE VARIABLE V_ERRORES VARCHAR(16000);
DECLARE VARIABLE V_LINEA BLOB SUB_TYPE TEXT;
DECLARE VARIABLE V_PARTE VARCHAR(500);
DECLARE VARIABLE V_IDX INTEGER;
DECLARE VARIABLE V_FILA INTEGER;
DECLARE VARIABLE V_COLUMNA_TXT VARCHAR(500);
DECLARE VARIABLE V_COLUMNA INTEGER;
DECLARE VARIABLE V_CAMPO VARCHAR(500);
DECLARE VARIABLE V_NEGATIVO VARCHAR(500);
DECLARE VARIABLE V_SEP_FECHA VARCHAR(500);
DECLARE VARIABLE V_SEP_DECIMAL VARCHAR(500);
DECLARE VARIABLE V_VALOR_DEBE VARCHAR(500);
DECLARE VARIABLE V_VALOR_HABER VARCHAR(500);
DECLARE VARIABLE V_COLUMNAS VARCHAR(8000);
DECLARE VARIABLE V_CAMPOS VARCHAR(8000);
DECLARE VARIABLE V_TIENE_FECHA SMALLINT;
DECLARE VARIABLE V_TIENE_DEBE SMALLINT;
DECLARE VARIABLE V_TIENE_HABER SMALLINT;
DECLARE VARIABLE V_FILA_TIPO INTEGER;
DECLARE VARIABLE V_TIPO_VALOR_DEBE VARCHAR(500);
DECLARE VARIABLE V_TIPO_VALOR_HABER VARCHAR(500);
DECLARE VARIABLE V_LF CHAR(1);
BEGIN
  V_LF = ASCII_CHAR(10);
  V_ERRORES = '';
  V_COLUMNAS = '|';
  V_CAMPOS = '|';
  V_FILA = 0;
  V_TIENE_FECHA = 0;
  V_TIENE_DEBE = 0;
  V_TIENE_HABER = 0;
  V_FILA_TIPO = NULL;

  -- Cabecera
  IF (:P_COD_BANCO IS NULL) THEN
    V_ERRORES = :V_ERRORES || 'Falta elegir el banco del formato.' || :V_LF;

  IF (TRIM(COALESCE(:P_CARACTER_SEPARADOR, '')) = '') THEN
    V_ERRORES = :V_ERRORES || 'Falta el separador de columnas del archivo (por ejemplo ;).' || :V_LF;

  -- Detalle: una línea por fila de la grilla
  FOR
    SELECT PART
    FROM SPLIT_STRING3(:P_DETALLE, ASCII_CHAR(10))
    INTO :V_LINEA
  DO
  BEGIN
    V_LINEA = REPLACE(:V_LINEA, ASCII_CHAR(13), '');
    IF (TRIM(:V_LINEA) = '') THEN
      CONTINUE;

    V_FILA = :V_FILA + 1;
    V_COLUMNA_TXT = '';
    V_CAMPO = '';
    V_NEGATIVO = '';
    V_SEP_FECHA = '';
    V_SEP_DECIMAL = '';
    V_VALOR_DEBE = '';
    V_VALOR_HABER = '';
    V_IDX = 0;

    FOR
      SELECT PART
      FROM SPLIT_STRING_DELIMITADOR(:V_LINEA, '|', '')
      INTO :V_PARTE
    DO
    BEGIN
      V_IDX = :V_IDX + 1;
      V_PARTE = TRIM(COALESCE(:V_PARTE, ''));
      IF (:V_IDX = 1) THEN V_COLUMNA_TXT = :V_PARTE;
      ELSE IF (:V_IDX = 2) THEN V_CAMPO = UPPER(:V_PARTE);
      ELSE IF (:V_IDX = 3) THEN V_NEGATIVO = UPPER(:V_PARTE);
      ELSE IF (:V_IDX = 4) THEN V_SEP_FECHA = :V_PARTE;
      ELSE IF (:V_IDX = 5) THEN V_SEP_DECIMAL = :V_PARTE;
      ELSE IF (:V_IDX = 6) THEN V_VALOR_DEBE = :V_PARTE;
      ELSE IF (:V_IDX = 7) THEN V_VALOR_HABER = :V_PARTE;
    END

    -- Columna del archivo
    IF (:V_COLUMNA_TXT = '') THEN
      V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': falta la columna del archivo.' || :V_LF;
    ELSE IF (CHAR_LENGTH(:V_COLUMNA_TXT) > 4 OR :V_COLUMNA_TXT NOT SIMILAR TO '[0-9]+') THEN
      V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': la columna del archivo debe ser un número (1 = primera).' || :V_LF;
    ELSE
    BEGIN
      V_COLUMNA = CAST(:V_COLUMNA_TXT AS INTEGER);
      IF (:V_COLUMNA < 1) THEN
        V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': la columna del archivo debe ser 1 o más.' || :V_LF;
      ELSE IF (POSITION('|' || :V_COLUMNA || '|' IN :V_COLUMNAS) > 0) THEN
        V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': la columna ' || :V_COLUMNA || ' está repetida.' || :V_LF;
      ELSE
        V_COLUMNAS = :V_COLUMNAS || :V_COLUMNA || '|';
    END

    -- Dato que contiene la columna
    IF (:V_CAMPO = '') THEN
      V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': falta elegir el dato que contiene la columna.' || :V_LF;
    ELSE IF (NOT EXISTS (SELECT 1 FROM PROC_LIST_CAMPOS_REF_CARTOLA P WHERE P.CAMPO_REFERENCIA = :V_CAMPO)) THEN
      V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': ' || :V_CAMPO || ' no es un dato válido; elegirlo de la lista.' || :V_LF;
    ELSE IF (POSITION('|' || :V_CAMPO || '|' IN :V_CAMPOS) > 0) THEN
      V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': ' || :V_CAMPO || ' ya está en otra fila (cada dato va una sola vez).' || :V_LF;
    ELSE
    BEGIN
      V_CAMPOS = :V_CAMPOS || :V_CAMPO || '|';

      IF (:V_CAMPO = 'FECHA') THEN
      BEGIN
        V_TIENE_FECHA = 1;
        IF (:V_SEP_FECHA = '') THEN
          V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': la fecha necesita el separador de fecha (por ejemplo /).' || :V_LF;
      END

      IF (:V_CAMPO = 'DEBE' OR :V_CAMPO = 'HABER') THEN
      BEGIN
        IF (:V_CAMPO = 'DEBE') THEN
          V_TIENE_DEBE = 1;
        ELSE
          V_TIENE_HABER = 1;

        IF (:V_SEP_DECIMAL = '') THEN
          V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': el importe necesita el separador decimal (, o .), aunque el banco no use decimales.' || :V_LF;

        IF (:V_NEGATIVO <> '' AND :V_NEGATIVO <> 'DEBE' AND :V_NEGATIVO <> 'HABER') THEN
          V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': "si el importe viene negativo" solo admite DEBE (débito) o HABER (crédito).' || :V_LF;
        ELSE IF (:V_NEGATIVO = :V_CAMPO) THEN
          V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': "si el importe viene negativo" debe ser el contrario de esta columna.' || :V_LF;
      END
      ELSE IF (:V_NEGATIVO <> '') THEN
        V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA || ': "si el importe viene negativo" solo aplica a una columna de importe (DEBE o HABER).' || :V_LF;

      IF (:V_CAMPO = 'TIPO_MOVIMIENTO') THEN
      BEGIN
        V_FILA_TIPO = :V_FILA;
        V_TIPO_VALOR_DEBE = :V_VALOR_DEBE;
        V_TIPO_VALOR_HABER = :V_VALOR_HABER;
      END
    END
  END

  -- Reglas del formato completo
  IF (:V_FILA = 0) THEN
    V_ERRORES = :V_ERRORES || 'Falta cargar al menos una columna del archivo.' || :V_LF;
  ELSE
  BEGIN
    IF (:V_TIENE_FECHA = 0) THEN
      V_ERRORES = :V_ERRORES || 'Falta la columna de fecha (dato FECHA).' || :V_LF;

    IF (:V_TIENE_DEBE = 0 AND :V_TIENE_HABER = 0) THEN
      V_ERRORES = :V_ERRORES || 'Falta la columna de importe (dato DEBE y/o HABER).' || :V_LF;

    IF (:V_FILA_TIPO IS NOT NULL) THEN
    BEGIN
      IF (:V_TIENE_DEBE = 1 OR :V_TIENE_HABER = 0) THEN
        V_ERRORES = :V_ERRORES || 'Con columna de tipo de movimiento, el importe va en una sola columna configurada como HABER (crédito); la columna de tipo marca cuáles son débitos.' || :V_LF;

      IF (:V_TIPO_VALOR_HABER = '' OR :V_TIPO_VALOR_DEBE = '') THEN
        V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA_TIPO || ': cargar el código que usa el banco para los débitos y el de los créditos.' || :V_LF;
      ELSE IF (:V_TIPO_VALOR_HABER = :V_TIPO_VALOR_DEBE) THEN
        V_ERRORES = :V_ERRORES || 'Fila ' || :V_FILA_TIPO || ': el código de débito y el de crédito deben ser distintos.' || :V_LF;
    END
  END

  IF (:V_ERRORES = '') THEN
  BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
  END
  ELSE
  BEGIN
    RESULTADO = 0;
    V_ERRORES = TRIM(TRAILING ASCII_CHAR(10) FROM :V_ERRORES);
    IF (CHAR_LENGTH(:V_ERRORES) > 500) THEN
      MENSAJE_ERROR = LEFT(:V_ERRORES, 497) || '...';
    ELSE
      MENSAJE_ERROR = :V_ERRORES;
  END

  SUSPEND;
END^

SET TERM ; ^
