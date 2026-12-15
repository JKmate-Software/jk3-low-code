-- =====================================================================================
-- Importar Cartola: ignorar los registros al pie del extracto y fechas con hora
-- (abm/ImportarCartola, 1111210215) - change dreg-importar-cartola-lineas-al-pie
-- Para clientes que ya tienen implementado el circuito de conciliación bancaria.
-- Solo procedures y una excepción: no hay formularios, funciones externas ni tablas.
-- Lo corre el desarrollador a mano (SQLHammer). Codificación: UTF-8, con acentos reales;
-- conectar con charset ISO8859_1 (el de la base) o UTF8, nunca NONE.
--
-- Corrige: "string right truncation expected length 10, actual 21" en PRV_LEER_LINEAS_CARTOLA
-- al importar o ver la vista previa de un archivo con totales/notas después del detalle, o con
-- fechas que traen hora ("02/11/2026 00:00:00").
--
-- Contenido, en este orden (todo CREATE OR ALTER, reejecutable):
--   01  EX_CARTOLA_FECHA_INVALIDA   excepción nueva.
--   02  PRV_VALIDAR_FECHA_LINEA     procedure privado nuevo, solo lectura. Lo usa 03.
--   03  PRV_LEER_LINEAS_CARTOLA     REEMPLAZA al existente, misma firma de entrada y salida.
--       Lo usan PROC_IMPORT_CARTOLA y PROC_LIST_VISTA_PREVIA_CARTOLA, que no se tocan.
-- No hace falta reiniciar el webservice.
--
-- ESTADO: aplicado y verificado en DESARROLLO el 2026-12-04 (helper, pie con texto en la celda de fecha
-- y en una de importe, fecha con hora, fecha inválida en medio, celda vacía en medio, sin fecha válida y
-- formato sin columna FECHA). Aun así, probarlo en una base de testing antes de correrlo en producción.
--
-- Antes de correr:
--   a) Paso 0 (comentado, más abajo): verifica que existan el lector actual y los procedures que usa.
--   b) RESPALDAR el PRV_LEER_LINEAS_CARTOLA actual (SQLHammer: Extract DDL del procedure, guardarlo
--      como archivo). Es lo único existente que este script reemplaza; la reversión lo necesita.
--
-- Después de correr: verificación comentada al final del archivo, y probar con el Excel que falló
-- (vista previa e importación: sin error, con el aviso de líneas sin fecha ignoradas).
-- =====================================================================================


-- -------------------------------------------------------------------------------------
-- 00 - VERIFICACIÓN PREVIA (correr sola, antes del resto; no modifica nada)
-- Debe devolver 5 filas con EXISTE = 1. Si alguna da 0, no seguir.
-- -------------------------------------------------------------------------------------
/*
SELECT 'PRV_LEER_LINEAS_CARTOLA' AS PROCEDIMIENTO,
       (SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PRV_LEER_LINEAS_CARTOLA') AS EXISTE FROM RDB$DATABASE
UNION ALL SELECT 'SPLIT_STRING_DELIMITADOR',
       (SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'SPLIT_STRING_DELIMITADOR') FROM RDB$DATABASE
UNION ALL SELECT 'PROC_LIMPIAR_CARACTERES_CONTROL',
       (SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LIMPIAR_CARACTERES_CONTROL') FROM RDB$DATABASE
UNION ALL SELECT 'PROC_LIMPIAR_NUMERO',
       (SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LIMPIAR_NUMERO') FROM RDB$DATABASE
UNION ALL SELECT 'PROC_FECHA_STR_TO_DATE',
       (SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_FECHA_STR_TO_DATE') FROM RDB$DATABASE;
*/


-- -------------------------------------------------------------------------------------
-- 01 - EX_CARTOLA_FECHA_INVALIDA (excepción nueva)
-- La lanza PRV_LEER_LINEAS_CARTOLA cuando una celda de fecha no tiene el formato del archivo.
-- Inverso: DROP EXCEPTION EX_CARTOLA_FECHA_INVALIDA; (después de restaurar el lector)
-- -------------------------------------------------------------------------------------
CREATE OR ALTER EXCEPTION EX_CARTOLA_FECHA_INVALIDA 'La fecha de una línea de la cartola no tiene el formato del archivo';
COMMIT;


-- -------------------------------------------------------------------------------------
-- 02 - PRV_VALIDAR_FECHA_LINEA (nuevo, privado; solo lectura). Lo usa 03.
-- Inverso: DROP PROCEDURE PRV_VALIDAR_FECHA_LINEA; (después de restaurar el lector)
-- -------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_VALIDAR_FECHA_LINEA (
    P_LINEA BLOB SUB_TYPE TEXT,
    P_CARACTER_SEPARADOR VARCHAR(1),
    P_DELIMITADOR_CADENA VARCHAR(5),
    P_NUMERO_COLUMNA INTEGER,
    P_SEPARADOR_FECHA VARCHAR(1)
)
RETURNS (
    CELDA VARCHAR(100),
    FECHA_TEXTO VARCHAR(10),
    VALIDA SMALLINT
)
AS
/*
  Nombre: PRV_VALIDAR_FECHA_LINEA
  Descripción: Dice si la celda de fecha de una línea de cartola tiene forma de fecha, sin convertirla.
    P_LINEA es la línea ya recortada (caracteres a excluir aplicados); P_NUMERO_COLUMNA es la columna
    de la fila FECHA del formato (1 = primera). Se usa el texto anterior al primer espacio (una fecha
    con hora "02/11/2026 00:00:00" vale como la fecha). Es válida si, sin el separador de fecha, son
    solo dígitos (4 a 8) y hay exactamente dos separadores, con un total de hasta 10 caracteres; sin
    separador en el formato, 6 a 8 dígitos. CELDA devuelve el texto de la celda (hasta 100
    caracteres; vacío si no hay celda) y FECHA_TEXTO la fecha reconocida (vacío si no es válida). Es
    un filtro previo: una fecha imposible (31/02) la rechaza después PROC_FECHA_STR_TO_DATE.
  Precondiciones: ninguna; con P_NUMERO_COLUMNA nulo devuelve VALIDA = 0.
  Postcondiciones: no modifica datos ni lanza excepciones por el contenido de la celda.
  Última modificación: 2026-11-26 dreg - change dreg-importar-cartola-lineas-al-pie: creación.
*/
DECLARE VARIABLE V_PARTE VARCHAR(500);
DECLARE VARIABLE V_IDX INTEGER;
DECLARE VARIABLE V_TOKEN VARCHAR(500);
DECLARE VARIABLE V_SOLO VARCHAR(500);
DECLARE VARIABLE V_SEP VARCHAR(1);
DECLARE VARIABLE V_POS INTEGER;
BEGIN
  CELDA = '';
  FECHA_TEXTO = '';
  VALIDA = 0;
  V_SEP = COALESCE(:P_SEPARADOR_FECHA, '');
  V_IDX = 1;

  BUSCAR:
  FOR
    SELECT LEFT(PART, 500)
    FROM SPLIT_STRING_DELIMITADOR(:P_LINEA, :P_CARACTER_SEPARADOR, :P_DELIMITADOR_CADENA)
    INTO :V_PARTE
  DO
  BEGIN
    IF (:V_IDX = :P_NUMERO_COLUMNA) THEN
    BEGIN
      SELECT TRIM(P.TEXTO_LIMPIO)
      FROM PROC_LIMPIAR_CARACTERES_CONTROL(:V_PARTE) P
      INTO :V_TOKEN;
      CELDA = LEFT(:V_TOKEN, 100);

      V_POS = POSITION(' ' IN :V_TOKEN);
      IF (:V_POS > 1) THEN
        V_TOKEN = LEFT(:V_TOKEN, :V_POS - 1);

      IF (:V_TOKEN <> '' AND CHAR_LENGTH(:V_TOKEN) <= 10) THEN
      BEGIN
        IF (:V_SEP = '') THEN
          V_SOLO = :V_TOKEN;
        ELSE
          V_SOLO = REPLACE(:V_TOKEN, :V_SEP, '');

        IF (:V_SOLO SIMILAR TO '[0-9]+') THEN
        BEGIN
          IF (:V_SEP = '') THEN
          BEGIN
            IF (CHAR_LENGTH(:V_SOLO) BETWEEN 6 AND 8) THEN
              VALIDA = 1;
          END
          ELSE
          BEGIN
            IF (CHAR_LENGTH(:V_TOKEN) - CHAR_LENGTH(:V_SOLO) = 2
              AND CHAR_LENGTH(:V_SOLO) BETWEEN 4 AND 8) THEN
              VALIDA = 1;
          END
        END

        IF (:VALIDA = 1) THEN
          FECHA_TEXTO = :V_TOKEN;
      END

      LEAVE BUSCAR;
    END

    V_IDX = :V_IDX + 1;
  END

  SUSPEND;
END^

SET TERM ; ^
COMMIT;


-- -------------------------------------------------------------------------------------
-- 03 - PRV_LEER_LINEAS_CARTOLA (REEMPLAZA al existente; misma firma). Requiere 01 y 02.
-- Ignora lo posterior a la última línea con fecha válida y lee fechas con hora.
-- Reversión: restaurar el DDL respaldado antes de correr este script.
-- -------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_LEER_LINEAS_CARTOLA (
    P_COD_FORMATO INTEGER,
    P_TEXTO BLOB SUB_TYPE TEXT
)
RETURNS (
    NRO_LINEA INTEGER,
    FECHA DATE,
    DEBE NUMERIC(18, 3),
    HABER NUMERIC(18, 3),
    CONCEPTO VARCHAR(100),
    NRO_COMPROBANTE VARCHAR(100),
    NRO_CHEQUE VARCHAR(50),
    NRO_CUPON VARCHAR(50),
    COD_INTERNO INTEGER,
    CODIGO_BANCO VARCHAR(6),
    CUENTA_CORRIENTE VARCHAR(50),
    FOLIO_CARTOLA VARCHAR(10),
    CODIGO_OFICINA VARCHAR(14),
    FILLER VARCHAR(15),
    TIPO_MOVIMIENTO VARCHAR(25),
    SERIAL VARCHAR(20),
    CODIGO_SUCURSAL INTEGER,
    NUMERO_FOLIO VARCHAR(10),
    GLOSA VARCHAR(100),
    MARCA_DOCUMENTO VARCHAR(20),
    NUMERO_DOCUMENTO VARCHAR(20),
    NOMBRE_SUCURSAL VARCHAR(100),
    CODIGO_GLOSA VARCHAR(25),
    COD_MOVIMIENTO_BANCO VARCHAR(30),
    SALDO_INICIAL NUMERIC(18, 3),
    CIUDAD VARCHAR(70),
    SALDO NUMERIC(18, 3),
    SIN_FECHA SMALLINT
)
AS
/*
  Nombre: PRV_LEER_LINEAS_CARTOLA
  Descripción: Lee el texto de una cartola bancaria con un formato de FORMATOS_CARTOLAS_BANCOS /
    DET_FORMATOS_CARTOLAS_BANCOS y devuelve una fila por movimiento, sin grabar nada. NRO_LINEA es la
    línea física del texto recibido. Convención: el formato habla en el idioma del banco; la columna
    DEBE (débito/cargo del banco) se devuelve en HABER y la HABER (crédito/abono) en DEBE, como
    graba CARTOLAS_BANCOS. Con columna TIPO_MOVIMIENTO, el importe va en la columna HABER del formato
    y las filas cuyo tipo es igual a VALOR_HABER (código de débito) pasan a HABER. SIN_FECHA = 1
    marca una línea sin fecha en un formato que tiene columna FECHA (por ejemplo la fila de totales
    de una planilla): quien llama la descarta y la cuenta aparte.
  Precondiciones: P_COD_FORMATO existe; P_TEXTO con líneas separadas por LF.
  Postcondiciones: no modifica datos. Un valor que no se puede convertir propaga la excepción.
  Última modificación: 2026-11-18 dreg - change dreg-importar-cartola-entendible: creación a partir
    de la lectura de PROC_IMPORT_CARTOLA, con celda vacía que ocupa su columna (F-01), códigos de
    tipo leídos de su fila (F-08), fecha por línea (F-20) y sin destinos técnicos (F-12).
  2026-11-19 dreg - change dreg-importar-cartola-excel: salida SIN_FECHA.
  2026-11-26 dreg - change dreg-importar-cartola-lineas-al-pie: la celda de fecha se valida antes de
    convertirla (PRV_VALIDAR_FECHA_LINEA; una fecha con hora vale como la fecha); toda línea posterior a
    la última con fecha válida (totales, notas al pie) se marca SIN_FECHA y se descarta sin leer sus demás
    celdas; una fecha no vacía e inválida entre líneas válidas lanza EX_CARTOLA_FECHA_INVALIDA con el
    número de línea. Formato sin columna FECHA: sin cambios.
*/
DECLARE VARIABLE V_LINEA BLOB SUB_TYPE TEXT;
DECLARE VARIABLE V_COLUMNA BLOB SUB_TYPE TEXT;
DECLARE VARIABLE V_IDX INTEGER;
DECLARE VARIABLE V_LEIDAS INTEGER;
DECLARE VARIABLE V_CARACTER_SEPARADOR VARCHAR(1);
DECLARE VARIABLE V_CANT_FILAS_EXCLUIR INTEGER;
DECLARE VARIABLE V_CANT_DERECHA_EXCLUIR INTEGER;
DECLARE VARIABLE V_CANT_IZQUIERDA_EXCLUIR INTEGER;
DECLARE VARIABLE V_DELIMITADOR_CADENA VARCHAR(5);
DECLARE VARIABLE V_TIPO_DATO T_TIPO_DATO;
DECLARE VARIABLE V_CAMPO VARCHAR(30);
DECLARE VARIABLE V_NEGATIVO VARCHAR(30);
DECLARE VARIABLE V_FORMATO_FECHA VARCHAR(8);
DECLARE VARIABLE V_SEPARADOR_FECHA CHAR(1);
DECLARE VARIABLE V_SEPARADOR_DECIMAL CHAR(1);
DECLARE VARIABLE V_SEPARADOR_MILES CHAR(1);
DECLARE VARIABLE V_USAR_VALOR_ABSOLUTO SMALLINT;
DECLARE VARIABLE V_COLUMNA_FECHA DATE;
DECLARE VARIABLE V_VALOR_DEBE VARCHAR(20);
DECLARE VARIABLE V_VALOR_HABER VARCHAR(20);
DECLARE VARIABLE V_TIENE_FECHA SMALLINT;
DECLARE VARIABLE V_COL_FECHA INTEGER;
DECLARE VARIABLE V_SEP_FECHA_FMT VARCHAR(1);
DECLARE VARIABLE V_ULTIMA_VALIDA INTEGER;
DECLARE VARIABLE V_VALIDA SMALLINT;
DECLARE VARIABLE V_CELDA VARCHAR(100);
DECLARE VARIABLE V_LINEA_PRE BLOB SUB_TYPE TEXT;
DECLARE VARIABLE V_NRO_PRE INTEGER;
DECLARE VARIABLE V_LEIDAS_PRE INTEGER;
BEGIN
  SELECT C.CARACTER_SEPARADOR, COALESCE(C.CANT_FILAS_EXCLUIR, 0),
    COALESCE(C.CANT_DERECHA_EXCLUIR, 0), COALESCE(C.CANT_IZQUIERDA_EXCLUIR, 0),
    COALESCE(C.DELIMITADOR_CADENA, '')
  FROM FORMATOS_CARTOLAS_BANCOS C
  WHERE C.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO
  INTO :V_CARACTER_SEPARADOR, :V_CANT_FILAS_EXCLUIR,
    :V_CANT_DERECHA_EXCLUIR, :V_CANT_IZQUIERDA_EXCLUIR, :V_DELIMITADOR_CADENA;

  -- Códigos de tipo de movimiento: de la fila TIPO_MOVIMIENTO (F-08); si no los tiene, de cualquier
  -- fila del formato (los formatos anteriores los repetían en todas).
  V_VALOR_DEBE = '';
  V_VALOR_HABER = '';
  SELECT FIRST 1 COALESCE(D.VALOR_DEBE, ''), COALESCE(D.VALOR_HABER, '')
  FROM DET_FORMATOS_CARTOLAS_BANCOS D
  WHERE D.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO AND D.CAMPO_REFERENCIA = 'TIPO_MOVIMIENTO'
  INTO :V_VALOR_DEBE, :V_VALOR_HABER;

  IF (:V_VALOR_DEBE = '' OR :V_VALOR_HABER = '') THEN
    SELECT COALESCE(MAX(D.VALOR_DEBE), ''), COALESCE(MAX(D.VALOR_HABER), '')
    FROM DET_FORMATOS_CARTOLAS_BANCOS D
    WHERE D.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO
    INTO :V_VALOR_DEBE, :V_VALOR_HABER;

  V_TIENE_FECHA = IIF(EXISTS(SELECT 1 FROM DET_FORMATOS_CARTOLAS_BANCOS D
    WHERE D.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO AND D.CAMPO_REFERENCIA = 'FECHA'), 1, 0);

  -- Pasada previa: última línea de datos con fecha válida; lo que viene después es el pie del archivo
  V_COL_FECHA = NULL;
  V_SEP_FECHA_FMT = '';
  V_ULTIMA_VALIDA = 0;

  IF (:V_TIENE_FECHA = 1) THEN
  BEGIN
    SELECT FIRST 1 D.NUMERO_COLUMNA, COALESCE(D.SEPARADOR_FECHA, '')
    FROM DET_FORMATOS_CARTOLAS_BANCOS D
    WHERE D.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO AND D.CAMPO_REFERENCIA = 'FECHA'
    INTO :V_COL_FECHA, :V_SEP_FECHA_FMT;

    V_NRO_PRE = 0;
    V_LEIDAS_PRE = 0;
    FOR
      SELECT PART
      FROM SPLIT_STRING3(:P_TEXTO, ASCII_CHAR(10))
      INTO :V_LINEA_PRE
    DO
    BEGIN
      V_NRO_PRE = :V_NRO_PRE + 1;

      IF (TRIM(:V_LINEA_PRE) = '') THEN
        CONTINUE;

      V_LEIDAS_PRE = :V_LEIDAS_PRE + 1;
      IF (:V_LEIDAS_PRE <= :V_CANT_FILAS_EXCLUIR) THEN
        CONTINUE;

      V_LINEA_PRE = SUBSTRING(:V_LINEA_PRE FROM 1 + :V_CANT_IZQUIERDA_EXCLUIR
        FOR CHAR_LENGTH(:V_LINEA_PRE) - :V_CANT_DERECHA_EXCLUIR - :V_CANT_IZQUIERDA_EXCLUIR);

      V_VALIDA = 0;
      SELECT V.VALIDA
      FROM PRV_VALIDAR_FECHA_LINEA(:V_LINEA_PRE, :V_CARACTER_SEPARADOR, :V_DELIMITADOR_CADENA,
        :V_COL_FECHA, :V_SEP_FECHA_FMT) V
      INTO :V_VALIDA;

      IF (:V_VALIDA = 1) THEN
        V_ULTIMA_VALIDA = :V_NRO_PRE;
    END
  END

  NRO_LINEA = 0;
  V_LEIDAS = 0;

  FOR
    SELECT PART
    FROM SPLIT_STRING3(:P_TEXTO, ASCII_CHAR(10))
    INTO :V_LINEA
  DO
  BEGIN
    NRO_LINEA = :NRO_LINEA + 1;

    IF (TRIM(:V_LINEA) = '') THEN
      CONTINUE;

    V_LEIDAS = :V_LEIDAS + 1;
    IF (:V_LEIDAS <= :V_CANT_FILAS_EXCLUIR) THEN
      CONTINUE;

    FECHA = NULL;
    DEBE = NULL;
    HABER = NULL;
    CONCEPTO = NULL;
    NRO_COMPROBANTE = NULL;
    NRO_CHEQUE = NULL;
    NRO_CUPON = NULL;
    COD_INTERNO = NULL;
    CODIGO_BANCO = NULL;
    CUENTA_CORRIENTE = NULL;
    FOLIO_CARTOLA = NULL;
    CODIGO_OFICINA = NULL;
    FILLER = NULL;
    TIPO_MOVIMIENTO = NULL;
    SERIAL = NULL;
    CODIGO_SUCURSAL = NULL;
    NUMERO_FOLIO = NULL;
    GLOSA = NULL;
    MARCA_DOCUMENTO = NULL;
    NUMERO_DOCUMENTO = NULL;
    NOMBRE_SUCURSAL = NULL;
    CODIGO_GLOSA = NULL;
    COD_MOVIMIENTO_BANCO = NULL;
    SALDO_INICIAL = NULL;
    CIUDAD = NULL;
    SALDO = NULL;
    V_COLUMNA_FECHA = NULL;

    V_LINEA = SUBSTRING(:V_LINEA FROM 1 + :V_CANT_IZQUIERDA_EXCLUIR
      FOR CHAR_LENGTH(:V_LINEA) - :V_CANT_DERECHA_EXCLUIR - :V_CANT_IZQUIERDA_EXCLUIR);
    V_IDX = 1;

    -- Fecha válida antes de leer el resto de la línea: el pie (después de la última fecha válida) se
    -- descarta entero; una fecha inválida entre datos válidos corta con un mensaje claro
    IF (:V_TIENE_FECHA = 1) THEN
    BEGIN
      V_VALIDA = 0;
      V_CELDA = '';
      SELECT V.CELDA, V.VALIDA
      FROM PRV_VALIDAR_FECHA_LINEA(:V_LINEA, :V_CARACTER_SEPARADOR, :V_DELIMITADOR_CADENA,
        :V_COL_FECHA, :V_SEP_FECHA_FMT) V
      INTO :V_CELDA, :V_VALIDA;

      IF (:V_VALIDA = 0) THEN
      BEGIN
        IF (:V_CELDA <> '' AND :NRO_LINEA < :V_ULTIMA_VALIDA) THEN
          EXCEPTION EX_CARTOLA_FECHA_INVALIDA 'Línea ' || CAST(:NRO_LINEA AS VARCHAR(10))
            || ': la fecha "' || :V_CELDA || '" no tiene el formato del archivo. Revise esa línea o el formato.';

        SIN_FECHA = 1;
        SUSPEND;
        CONTINUE;
      END
    END

    FOR
      SELECT PART
      FROM SPLIT_STRING_DELIMITADOR(:V_LINEA, :V_CARACTER_SEPARADOR, :V_DELIMITADOR_CADENA)
      INTO :V_COLUMNA
    DO
    BEGIN
      SELECT TRIM(P.TEXTO_LIMPIO)
      FROM PROC_LIMPIAR_CARACTERES_CONTROL(:V_COLUMNA) P
      INTO :V_COLUMNA;

      -- Una celda vacía igual ocupa su columna (F-01)
      IF (:V_COLUMNA = '') THEN
      BEGIN
        V_IDX = :V_IDX + 1;
        CONTINUE;
      END

      V_CAMPO = NULL;

      SELECT D.TIPO_DATO, D.CAMPO_REFERENCIA, D.CAMPO_REFERENCIA_NEGATIVO,
        COALESCE(D.FORMATO_FECHA, 'DMA'), COALESCE(D.SEPARADOR_FECHA, ''),
        D.SEPARADOR_DECIMAL, D.SEPARADOR_MILES, COALESCE(D.USAR_VALOR_ABSOLUTO, 0)
      FROM DET_FORMATOS_CARTOLAS_BANCOS D
      WHERE D.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO AND D.NUMERO_COLUMNA = :V_IDX
      INTO :V_TIPO_DATO, :V_CAMPO, :V_NEGATIVO,
        :V_FORMATO_FECHA, :V_SEPARADOR_FECHA,
        :V_SEPARADOR_DECIMAL, :V_SEPARADOR_MILES, :V_USAR_VALOR_ABSOLUTO;

      IF (:V_CAMPO IS NOT NULL) THEN
      BEGIN
        IF (:V_TIPO_DATO = 'Fecha') THEN
        BEGIN
          -- Fecha con hora ("02/11/2026 00:00:00"): se usa solo lo anterior al primer espacio
          V_COLUMNA = LEFT(:V_COLUMNA, 100);
          IF (POSITION(' ' IN :V_COLUMNA) > 1) THEN
            V_COLUMNA = LEFT(:V_COLUMNA, POSITION(' ' IN :V_COLUMNA) - 1);

          SELECT LN.NUMERO
          FROM PROC_LIMPIAR_NUMERO(:V_COLUMNA, :V_SEPARADOR_FECHA, '', 0) LN
          INTO :V_COLUMNA;

          IF (CHAR_LENGTH(:V_COLUMNA) > 10) THEN
            EXCEPTION EX_CARTOLA_FECHA_INVALIDA 'Línea ' || CAST(:NRO_LINEA AS VARCHAR(10))
              || ': la fecha "' || CAST(LEFT(:V_COLUMNA, 30) AS VARCHAR(30))
              || '" no tiene el formato del archivo. Revise esa línea o el formato.';

          V_FORMATO_FECHA = REPLACE(:V_FORMATO_FECHA, 'A', 'AAAA');
          V_FORMATO_FECHA = REPLACE(:V_FORMATO_FECHA, 'M', 'MM');
          V_FORMATO_FECHA = REPLACE(:V_FORMATO_FECHA, 'D', 'DD');

          IF (:V_COLUMNA <> '') THEN
          BEGIN
            SELECT P.FECHA
            FROM PROC_FECHA_STR_TO_DATE(:V_COLUMNA, :V_FORMATO_FECHA, :V_SEPARADOR_FECHA) P
            INTO :V_COLUMNA_FECHA;
          END
        END
        ELSE IF (:V_TIPO_DATO IN ('Numérico', 'Entero')) THEN
        BEGIN
          SELECT LN.NUMERO
          FROM PROC_LIMPIAR_NUMERO(:V_COLUMNA, :V_SEPARADOR_MILES, :V_SEPARADOR_DECIMAL, 1) LN
          INTO :V_COLUMNA;

          IF (:V_COLUMNA = '') THEN
            V_COLUMNA = '0';

          IF (:V_SEPARADOR_MILES IS NOT NULL) THEN
            V_COLUMNA = REPLACE(:V_COLUMNA, :V_SEPARADOR_MILES, '');
          IF (:V_SEPARADOR_DECIMAL IS NOT NULL) THEN
            V_COLUMNA = REPLACE(:V_COLUMNA, :V_SEPARADOR_DECIMAL, '.');
        END

        IF (:V_CAMPO = 'FECHA') THEN
          FECHA = :V_COLUMNA_FECHA;

        -- Crédito/abono del banco: se graba en DEBE
        IF (:V_CAMPO = 'HABER') THEN
        BEGIN
          DEBE = CAST(:V_COLUMNA AS NUMERIC(18, 3));
          IF (:V_NEGATIVO = 'DEBE' AND DEBE < 0) THEN
          BEGIN
            HABER = IIF(:V_USAR_VALOR_ABSOLUTO = 1, ABS(DEBE), DEBE);
            DEBE = 0;
          END
          IF (:V_USAR_VALOR_ABSOLUTO = 1) THEN
            DEBE = ABS(DEBE);
        END

        -- Débito/cargo del banco: se graba en HABER
        IF (:V_CAMPO = 'DEBE') THEN
        BEGIN
          HABER = CAST(:V_COLUMNA AS NUMERIC(18, 3));
          IF (:V_NEGATIVO = 'HABER' AND HABER < 0) THEN
          BEGIN
            DEBE = IIF(:V_USAR_VALOR_ABSOLUTO = 1, ABS(HABER), HABER);
            HABER = 0;
          END
          IF (:V_USAR_VALOR_ABSOLUTO = 1) THEN
            HABER = ABS(HABER);
        END

        IF (:V_CAMPO = 'CONCEPTO') THEN
          CONCEPTO = SUBSTRING(:V_COLUMNA FROM 1 FOR 100);
        IF (:V_CAMPO = 'NRO_COMPROBANTE') THEN
          NRO_COMPROBANTE = LEFT(:V_COLUMNA, 100);
        IF (:V_CAMPO = 'NRO_CHEQUE') THEN
          NRO_CHEQUE = LEFT(:V_COLUMNA, 50);
        IF (:V_CAMPO = 'NRO_CUPON') THEN
          NRO_CUPON = LEFT(:V_COLUMNA, 50);
        IF (:V_CAMPO = 'COD_INTERNO') THEN
          COD_INTERNO = CAST(:V_COLUMNA AS INTEGER);
        IF (:V_CAMPO = 'CODIGO_BANCO') THEN
          CODIGO_BANCO = LEFT(:V_COLUMNA, 6);
        IF (:V_CAMPO = 'CUENTA_CORRIENTE') THEN
          CUENTA_CORRIENTE = LEFT(:V_COLUMNA, 50);
        IF (:V_CAMPO = 'FOLIO_CARTOLA') THEN
          FOLIO_CARTOLA = LEFT(:V_COLUMNA, 10);
        IF (:V_CAMPO = 'CODIGO_OFICINA') THEN
          CODIGO_OFICINA = LEFT(:V_COLUMNA, 14);
        IF (:V_CAMPO = 'FILLER') THEN
          FILLER = LEFT(:V_COLUMNA, 15);
        IF (:V_CAMPO = 'TIPO_MOVIMIENTO') THEN
          TIPO_MOVIMIENTO = LEFT(:V_COLUMNA, 25);
        IF (:V_CAMPO = 'SERIAL') THEN
          SERIAL = LEFT(:V_COLUMNA, 20);
        IF (:V_CAMPO = 'CODIGO_SUCURSAL') THEN
          CODIGO_SUCURSAL = CAST(:V_COLUMNA AS INTEGER);
        IF (:V_CAMPO = 'NUMERO_FOLIO') THEN
          NUMERO_FOLIO = LEFT(:V_COLUMNA, 10);
        IF (:V_CAMPO = 'GLOSA') THEN
          GLOSA = LEFT(:V_COLUMNA, 100);
        IF (:V_CAMPO = 'MARCA_DOCUMENTO') THEN
          MARCA_DOCUMENTO = LEFT(:V_COLUMNA, 20);
        IF (:V_CAMPO = 'NUMERO_DOCUMENTO') THEN
          NUMERO_DOCUMENTO = LEFT(:V_COLUMNA, 20);
        IF (:V_CAMPO = 'NOMBRE_SUCURSAL') THEN
          NOMBRE_SUCURSAL = LEFT(:V_COLUMNA, 100);
        IF (:V_CAMPO = 'CODIGO_GLOSA') THEN
          CODIGO_GLOSA = LEFT(:V_COLUMNA, 25);
        IF (:V_CAMPO = 'COD_MOVIMIENTO_BANCO') THEN
          COD_MOVIMIENTO_BANCO = LEFT(:V_COLUMNA, 30);
        IF (:V_CAMPO = 'SALDO_INICIAL') THEN
          SALDO_INICIAL = CAST(:V_COLUMNA AS NUMERIC(18, 3));
        IF (:V_CAMPO = 'CIUDAD') THEN
          CIUDAD = LEFT(:V_COLUMNA, 70);
        IF (:V_CAMPO = 'SALDO') THEN
          SALDO = CAST(:V_COLUMNA AS NUMERIC(18, 3));
      END

      V_IDX = :V_IDX + 1;
    END

    -- Importe en una sola columna (HABER del formato) + columna de tipo: los débitos van a HABER
    IF (:TIPO_MOVIMIENTO <> '' AND :V_VALOR_DEBE <> '' AND :V_VALOR_HABER <> '') THEN
    BEGIN
      IF (:TIPO_MOVIMIENTO = :V_VALOR_HABER) THEN
      BEGIN
        HABER = :DEBE;
        DEBE = 0;
      END
    END

    -- Línea sin fecha en un formato con fecha (totales, notas al pie): se marca, no se graba
    SIN_FECHA = IIF(:V_TIENE_FECHA = 1 AND FECHA IS NULL, 1, 0);

    SUSPEND;
  END
END^

SET TERM ; ^

COMMIT;


-- =====================================================================================
-- VERIFICACIÓN POSTERIOR (correr cada SELECT por separado; no graban nada)
-- =====================================================================================
/*
-- 1) Objetos creados (2 filas de procedure y 1 de excepción):
SELECT RDB$PROCEDURE_NAME FROM RDB$PROCEDURES
 WHERE RDB$PROCEDURE_NAME IN ('PRV_VALIDAR_FECHA_LINEA', 'PRV_LEER_LINEAS_CARTOLA');
SELECT RDB$EXCEPTION_NAME FROM RDB$EXCEPTIONS WHERE RDB$EXCEPTION_NAME = 'EX_CARTOLA_FECHA_INVALIDA';

-- 2) Fecha con hora: VALIDA = 1, FECHA_TEXTO = 02/11/2026
SELECT * FROM PRV_VALIDAR_FECHA_LINEA('02/11/2026 00:00:00;x', ';', '"', 1, '/');

-- 3) Pie con texto en la celda de fecha: VALIDA = 0 (CELDA con el texto)
SELECT * FROM PRV_VALIDAR_FECHA_LINEA('Total de movimientos:;1500', ';', '"', 1, '/');

-- 4) Con un formato real del cliente (reemplazar <COD_FORMATO> por el código del formato y el texto por
--    líneas de ese formato: 3 de datos + 2 de pie). Debe dar 3 movimientos y LINEAS_SIN_FECHA = 2:
-- SELECT * FROM PROC_LIST_VISTA_PREVIA_CARTOLA(<COD_FORMATO>, '<texto de prueba>');
*/


-- =====================================================================================
-- REVERSIÓN (solo si hay que volver atrás; en este orden)
-- =====================================================================================
/*
-- 1) Restaurar PRV_LEER_LINEAS_CARTOLA con el DDL respaldado antes de correr este script.
-- 2) Recién después, borrar lo nuevo (el lector viejo no los usa):
DROP PROCEDURE PRV_VALIDAR_FECHA_LINEA;
DROP EXCEPTION EX_CARTOLA_FECHA_INVALIDA;
COMMIT;
*/
