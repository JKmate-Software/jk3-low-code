-- =====================================================================================
-- Despliegue en FUTURO (testing): Importar Cartola entendible + importación de Excel
-- (abm/ImportarCartola)
-- Base destino: 192.168.101.118:C:\JAKEMATE\BASE\FUTURO6420260907.FDB (alias futuro64-test)
-- NO correr en producción (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) sin probarlo antes en testing.
-- Origen: DESARROLLO, changes dreg-importar-cartola-entendible (paso 3) y dreg-importar-cartola-excel.
-- Armado: 2026-11-19. Lo corre el desarrollador a mano (SQLHammer); no se registra en db-scripts/aplicados.
-- Codificación del archivo: UTF-8, con los acentos escritos tal cual (mismo texto que DESARROLLO).
--   En SQLHammer conectar con charset ISO8859_1 (el de la base) o UTF8, nunca NONE.
--
-- Requisito: el script de formatos_cartolas_bancos.sql ya corrido en testing (columnas
-- DET_FORMATOS_CARTOLAS_BANCOS.VALOR_DEBE / VALOR_HABER y NUMERO_COLUMNA = ORDEN). Ver la
-- verificación previa (paso 0).
--
-- Contenido (todo CREATE OR ALTER, reejecutable):
--   00  PROC_LIMPIAR_CARACTERES_CONTROL (nuevo en testing): quita CR, LF y TAB de una celda; lo usa 01.
--       Agregado el 2026-11-19 tras el primer intento en testing ("Procedure unknown
--       PROC_LIMPIAR_CARACTERES_CONTROL", sin cambios aplicados).
--   00b EX_CARTOLA_FECHA_INVALIDA (excepción nueva) y 00c PRV_VALIDAR_FECHA_LINEA (procedure privado nuevo):
--       los usa 01. Agregados el 2026-12-04 (change dreg-importar-cartola-lineas-al-pie).
--   01  PRV_LEER_LINEAS_CARTOLA (nuevo): lee la cartola con su formato; lo usan 02 y 03. Solo lectura.
--       Desde el 2026-12-04 ignora lo posterior a la última línea con fecha válida (totales, notas al pie),
--       lee fechas con hora y avisa con la línea cuando una fecha en medio de los datos no es válida.
--   02  PROC_IMPORT_CARTOLA (MODIFICA el existente): misma firma de entrada; agrega las salidas
--       LINEAS, TOTAL_DEBE, TOTAL_HABER y LINEAS_SIN_FECHA. Mensaje claro si el período está cerrado
--       o conciliado; ya no corre columnas con celdas vacías ni corta con descripciones largas;
--       no graba las líneas sin fecha (totales al pie).
--   03  PROC_LIST_VISTA_PREVIA_CARTOLA (nuevo): vista previa sin grabar. Solo lectura.
--
-- Queda fuera de este script:
--   - Formularios ImportarCartola (1111210215) y formatos_cartolas_bancos (100841252), sus eventos y
--     los webservices PROC_LIST_VISTA_PREVIA_CARTOLA (111741998) y PROC_GET_FOR_CART_BANC_X_BANCO
--     (111121204): llegan al bajar los formularios del VCS.
--   - La Función Externa LEER_EXCEL_CARTOLA (1117429): llega por el VCS. Después de bajarla hay que
--     REINICIAR el webservice de testing para que la compile. Sin ella, los CSV funcionan igual y un
--     Excel muestra "No se pudo leer el Excel".
--   - Formatos y períodos de prueba: se cargan desde las pantallas de testing.
--
-- ANTES DE CORRER: respaldar el PROC_IMPORT_CARTOLA actual de testing (en SQLHammer: Extract DDL del
-- procedure, guardarlo como archivo). Es lo único que este script reemplaza; la reversión del final lo
-- necesita. Desde DESARROLLO no se pudo leer testing (sin conexión al armar el script).
--
-- Verificación previa (paso 0), verificación posterior y reversión: al final del archivo, comentadas.
-- CORRER EL PASO 0 ANTES: si falta otro procedure auxiliar además de PROC_LIMPIAR_CARACTERES_CONTROL,
-- el script se corta igual que la primera vez.
-- =====================================================================================


-- -------------------------------------------------------------------------------------
-- 00 - PROC_LIMPIAR_CARACTERES_CONTROL (nuevo en testing; igual al de DESARROLLO)
-- Inverso: DROP PROCEDURE PROC_LIMPIAR_CARACTERES_CONTROL; (después de borrar 01)
-- -------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIMPIAR_CARACTERES_CONTROL (
    TEXTO_IN VARCHAR(500)
)
RETURNS (
    TEXTO_LIMPIO VARCHAR(500)
)
AS
BEGIN
  TEXTO_LIMPIO = COALESCE(:TEXTO_IN, '');
  TEXTO_LIMPIO = REPLACE(:TEXTO_LIMPIO, ASCII_CHAR(13), ''); -- CR
  TEXTO_LIMPIO = REPLACE(:TEXTO_LIMPIO, ASCII_CHAR(10), ''); -- LF
  TEXTO_LIMPIO = REPLACE(:TEXTO_LIMPIO, ASCII_CHAR(9), ''); -- TAB
  SUSPEND;
END^

SET TERM ; ^

COMMIT;


-- -------------------------------------------------------------------------------------
-- 00b - EX_CARTOLA_FECHA_INVALIDA (excepción nueva; change dreg-importar-cartola-lineas-al-pie)
-- La lanza 01 cuando una celda de fecha no tiene el formato del archivo.
-- Inverso: DROP EXCEPTION EX_CARTOLA_FECHA_INVALIDA; (después de borrar 01)
-- -------------------------------------------------------------------------------------
CREATE OR ALTER EXCEPTION EX_CARTOLA_FECHA_INVALIDA 'La fecha de una línea de la cartola no tiene el formato del archivo';
COMMIT;


-- -------------------------------------------------------------------------------------
-- 00c - PRV_VALIDAR_FECHA_LINEA (nuevo, privado; solo lectura). Lo usa 01.
-- Inverso: DROP PROCEDURE PRV_VALIDAR_FECHA_LINEA; (después de borrar 01)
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
-- 01 - PRV_LEER_LINEAS_CARTOLA (nuevo; con pie del extracto y fechas con hora)
-- Requiere 00, 00b y 00c. Ignora lo posterior a la última línea con fecha válida y lee fechas con hora.
-- Inverso: DROP PROCEDURE PRV_LEER_LINEAS_CARTOLA; (después de revertir 02 y borrar 03)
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


-- -------------------------------------------------------------------------------------
-- 02 - PROC_IMPORT_CARTOLA (modificación)
-- Inverso: volver a crear el PROC_IMPORT_CARTOLA respaldado antes de correr el script
-- -------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_IMPORT_CARTOLA (
    COD_FORMATO INTEGER,
    TEXTO BLOB SUB_TYPE TEXT,
    COD_CONCILIACION_ENTRA INTEGER,
    NRO_CUENTA_BANCO_ENTRA VARCHAR(35)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(100),
    LINEAS INTEGER,
    TOTAL_DEBE NUMERIC(18, 3),
    TOTAL_HABER NUMERIC(18, 3),
    LINEAS_SIN_FECHA INTEGER
)
AS
/*
  Nombre: PROC_IMPORT_CARTOLA
  Descripción: Importa la cartola de un banco con un formato (abm/ImportarCartola) en el período
    COD_CONCILIACION_ENTRA: reemplaza SEMI_CARTOLAS_BANCOS y CARTOLAS_BANCOS del período con las
    líneas que lee PRV_LEER_LINEAS_CARTOLA. RESULTADO = 1 con LINEAS y totales grabados (DEBE =
    créditos/abonos del banco, HABER = débitos/cargos); RESULTADO = 0 con MENSAJE_ERROR si el período
    está cerrado o ya tiene movimientos conciliados. NRO_CUENTA_BANCO_ENTRA no se usa (se conserva por
    compatibilidad del webservice). Las líneas sin fecha de un formato con fecha (SIN_FECHA de
    PRV_LEER_LINEAS_CARTOLA) no se graban y se cuentan en LINEAS_SIN_FECHA.
  Última modificación: 2026-11-18 dreg - change dreg-importar-cartola-entendible: lectura en
    PRV_LEER_LINEAS_CARTOLA, mensaje de período conciliado o cerrado (F-09), GLOSA de 20 caracteres
    (F-02), todos los datos copiados a CARTOLAS_BANCOS (F-12), totales devueltos.
  2026-11-19 dreg - change dreg-importar-cartola-excel: líneas sin fecha ignoradas y contadas.
*/
DECLARE VARIABLE V_COD_CARTOLA_IMPORTADA T_CLAVE_UNICA;
DECLARE VARIABLE V_COD_CARTOLA_BANCO T_CLAVE_UNICA;
DECLARE VARIABLE V_NRO_LINEA INTEGER;
DECLARE VARIABLE V_FECHA DATE;
DECLARE VARIABLE V_DEBE NUMERIC(18, 3);
DECLARE VARIABLE V_HABER NUMERIC(18, 3);
DECLARE VARIABLE V_CONCEPTO VARCHAR(100);
DECLARE VARIABLE V_NRO_COMPROBANTE VARCHAR(100);
DECLARE VARIABLE V_NRO_CHEQUE VARCHAR(50);
DECLARE VARIABLE V_NRO_CUPON VARCHAR(50);
DECLARE VARIABLE V_COD_INTERNO INTEGER;
DECLARE VARIABLE V_CODIGO_BANCO VARCHAR(6);
DECLARE VARIABLE V_CUENTA_CORRIENTE VARCHAR(50);
DECLARE VARIABLE V_FOLIO_CARTOLA VARCHAR(10);
DECLARE VARIABLE V_CODIGO_OFICINA VARCHAR(14);
DECLARE VARIABLE V_FILLER VARCHAR(15);
DECLARE VARIABLE V_TIPO_MOVIMIENTO VARCHAR(25);
DECLARE VARIABLE V_SERIAL VARCHAR(20);
DECLARE VARIABLE V_CODIGO_SUCURSAL INTEGER;
DECLARE VARIABLE V_NUMERO_FOLIO VARCHAR(10);
DECLARE VARIABLE V_GLOSA VARCHAR(100);
DECLARE VARIABLE V_MARCA_DOCUMENTO VARCHAR(20);
DECLARE VARIABLE V_NUMERO_DOCUMENTO VARCHAR(20);
DECLARE VARIABLE V_NOMBRE_SUCURSAL VARCHAR(100);
DECLARE VARIABLE V_CODIGO_GLOSA VARCHAR(25);
DECLARE VARIABLE V_COD_MOVIMIENTO_BANCO VARCHAR(30);
DECLARE VARIABLE V_SALDO_INICIAL NUMERIC(18, 3);
DECLARE VARIABLE V_CIUDAD VARCHAR(70);
DECLARE VARIABLE V_SALDO NUMERIC(18, 3);
DECLARE VARIABLE V_SIN_FECHA SMALLINT;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  LINEAS = 0;
  TOTAL_DEBE = 0;
  TOTAL_HABER = 0;
  LINEAS_SIN_FECHA = 0;

  IF (EXISTS(SELECT 1 FROM CONCILIACIONES_BANCARIAS C
    WHERE C.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_ENTRA AND C.FECHA_CIERRE IS NOT NULL)) THEN
  BEGIN
    MENSAJE_ERROR = 'El período está cerrado: no se puede importar la cartola.';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS(SELECT 1 FROM CARTOLAS_BANCOS_DET_CONCILIA D
    INNER JOIN CARTOLAS_BANCOS C ON C.COD_CARTOLA_BANCO = D.COD_CARTOLA_BANCO
    WHERE C.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_ENTRA)) THEN
  BEGIN
    MENSAJE_ERROR = 'El período ya tiene movimientos conciliados: desconcílielos antes de reimportar.';
    SUSPEND;
    EXIT;
  END

  DELETE FROM SEMI_CARTOLAS_BANCOS S
  WHERE S.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_ENTRA;

  DELETE FROM CARTOLAS_BANCOS C
  WHERE C.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_ENTRA;

  V_COD_CARTOLA_IMPORTADA = GEN_ID(GEN_CARTOLAS_IMPORTADAS, 1);

  FOR
    SELECT L.NRO_LINEA, L.FECHA, L.DEBE, L.HABER, L.CONCEPTO, L.NRO_COMPROBANTE, L.NRO_CHEQUE,
      L.NRO_CUPON, L.COD_INTERNO, L.CODIGO_BANCO, L.CUENTA_CORRIENTE, L.FOLIO_CARTOLA,
      L.CODIGO_OFICINA, L.FILLER, L.TIPO_MOVIMIENTO, L.SERIAL, L.CODIGO_SUCURSAL, L.NUMERO_FOLIO,
      L.GLOSA, L.MARCA_DOCUMENTO, L.NUMERO_DOCUMENTO, L.NOMBRE_SUCURSAL, L.CODIGO_GLOSA,
      L.COD_MOVIMIENTO_BANCO, L.SALDO_INICIAL, L.CIUDAD, L.SALDO, L.SIN_FECHA
    FROM PRV_LEER_LINEAS_CARTOLA(:COD_FORMATO, :TEXTO) L
    INTO :V_NRO_LINEA, :V_FECHA, :V_DEBE, :V_HABER, :V_CONCEPTO, :V_NRO_COMPROBANTE, :V_NRO_CHEQUE,
      :V_NRO_CUPON, :V_COD_INTERNO, :V_CODIGO_BANCO, :V_CUENTA_CORRIENTE, :V_FOLIO_CARTOLA,
      :V_CODIGO_OFICINA, :V_FILLER, :V_TIPO_MOVIMIENTO, :V_SERIAL, :V_CODIGO_SUCURSAL, :V_NUMERO_FOLIO,
      :V_GLOSA, :V_MARCA_DOCUMENTO, :V_NUMERO_DOCUMENTO, :V_NOMBRE_SUCURSAL, :V_CODIGO_GLOSA,
      :V_COD_MOVIMIENTO_BANCO, :V_SALDO_INICIAL, :V_CIUDAD, :V_SALDO, :V_SIN_FECHA
  DO
  BEGIN
    IF (:V_SIN_FECHA = 1) THEN
    BEGIN
      LINEAS_SIN_FECHA = :LINEAS_SIN_FECHA + 1;
      CONTINUE;
    END

    V_COD_CARTOLA_BANCO = GEN_ID(GEN_CARTOLAS_BANCOS, 1);

    INSERT INTO SEMI_CARTOLAS_BANCOS (COD_CARTOLA_BANCO, COD_CARTOLA_IMPORTADA, COD_CONCILIACION_BANCARIA,
      FECHA, DEBE, HABER, CONCEPTO, NRO_COMPROBANTE, NRO_CHEQUE, NRO_CUPON, COD_INTERNO, CODIGO_BANCO,
      CUENTA_CORRIENTE, FOLIO_CARTOLA, CODIGO_OFICINA, FILLER, TIPO_MOVIMIENTO, SERIAL, CODIGO_SUCURSAL,
      NUMERO_FOLIO, GLOSA, MARCA_DOCUMENTO, NUMERO_DOCUMENTO, NOMBRE_SUCURSAL, CODIGO_GLOSA,
      COD_MOVIMIENTO_BANCO, SALDO_INICIAL, NRO_CARTOLA, CIUDAD, SALDO)
    VALUES (:V_COD_CARTOLA_BANCO, :V_COD_CARTOLA_IMPORTADA, :COD_CONCILIACION_ENTRA,
      :V_FECHA, :V_DEBE, :V_HABER, :V_CONCEPTO, :V_NRO_COMPROBANTE, :V_NRO_CHEQUE, :V_NRO_CUPON,
      :V_COD_INTERNO, :V_CODIGO_BANCO, :V_CUENTA_CORRIENTE, :V_FOLIO_CARTOLA, :V_CODIGO_OFICINA,
      :V_FILLER, :V_TIPO_MOVIMIENTO, :V_SERIAL, :V_CODIGO_SUCURSAL, :V_NUMERO_FOLIO, :V_GLOSA,
      :V_MARCA_DOCUMENTO, :V_NUMERO_DOCUMENTO, :V_NOMBRE_SUCURSAL, :V_CODIGO_GLOSA,
      :V_COD_MOVIMIENTO_BANCO, :V_SALDO_INICIAL, :V_COD_CARTOLA_IMPORTADA, :V_CIUDAD, :V_SALDO);

    INSERT INTO CARTOLAS_BANCOS (COD_CONCILIACION_BANCARIA, FECHA, DEBE, HABER, CONCEPTO,
      NRO_COMPROBANTE, NRO_CHEQUE, NRO_CUPON, COD_INTERNO, COD_MOVIMIENTO_BANCO, ESTADO, CODIGO_BANCO,
      CUENTA_CORRIENTE, FOLIO_CARTOLA, CODIGO_OFICINA, FILLER, TIPO_MOVIMIENTO, SERIAL, CODIGO_SUCURSAL,
      NUMERO_FOLIO, GLOSA, MARCA_DOCUMENTO, NUMERO_DOCUMENTO, NOMBRE_SUCURSAL, CODIGO_GLOSA,
      SALDO_INICIAL, NRO_CARTOLA, CIUDAD, SALDO)
    VALUES (:COD_CONCILIACION_ENTRA, :V_FECHA, :V_DEBE, :V_HABER, :V_CONCEPTO,
      :V_NRO_COMPROBANTE, :V_NRO_CHEQUE, :V_NRO_CUPON, :V_COD_INTERNO, :V_COD_MOVIMIENTO_BANCO, 'Vigente',
      :V_CODIGO_BANCO, :V_CUENTA_CORRIENTE, :V_FOLIO_CARTOLA, :V_CODIGO_OFICINA, :V_FILLER,
      :V_TIPO_MOVIMIENTO, :V_SERIAL, :V_CODIGO_SUCURSAL, :V_NUMERO_FOLIO,
      LEFT(COALESCE(:V_GLOSA, :V_CONCEPTO), 20), :V_MARCA_DOCUMENTO, :V_NUMERO_DOCUMENTO,
      :V_NOMBRE_SUCURSAL, :V_CODIGO_GLOSA, :V_SALDO_INICIAL, :V_COD_CARTOLA_IMPORTADA, :V_CIUDAD, :V_SALDO);

    LINEAS = :LINEAS + 1;
    TOTAL_DEBE = :TOTAL_DEBE + COALESCE(:V_DEBE, 0);
    TOTAL_HABER = :TOTAL_HABER + COALESCE(:V_HABER, 0);
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^

COMMIT;


-- -------------------------------------------------------------------------------------
-- 03 - PROC_LIST_VISTA_PREVIA_CARTOLA (nuevo)
-- Inverso: DROP PROCEDURE PROC_LIST_VISTA_PREVIA_CARTOLA;
-- -------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_VISTA_PREVIA_CARTOLA (
    P_COD_FORMATO INTEGER,
    P_TEXTO BLOB SUB_TYPE TEXT,
    P_COD_CONCILIACION INTEGER
)
RETURNS (
    NRO_LINEA INTEGER,
    FECHA DATE,
    CONCEPTO VARCHAR(100),
    DEBITO NUMERIC(18, 3),
    CREDITO NUMERIC(18, 3),
    COD_MOVIMIENTO_BANCO VARCHAR(30),
    FUERA_PERIODO SMALLINT,
    TOTAL_LINEAS INTEGER,
    TOTAL_DEBITOS NUMERIC(18, 3),
    TOTAL_CREDITOS NUMERIC(18, 3),
    LINEAS_FUERA_PERIODO INTEGER,
    BANCO_DISTINTO SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    LINEAS_SIN_FECHA INTEGER
)
AS
/*
  Nombre: PROC_LIST_VISTA_PREVIA_CARTOLA
  Descripción: Lee la cartola con el formato, sin grabar nada, y devuelve las primeras 20 líneas en
    el idioma del banco (DEBITO = cargo, CREDITO = abono) con FUERA_PERIODO = 1 si la fecha cae fuera
    del extracto del período. Cada fila repite los totales de todo el archivo (líneas, débitos,
    créditos, líneas fuera del período) y BANCO_DISTINTO = 1 si el banco del formato no es el de la
    cuenta del período. Sin líneas: una fila con RESULTADO = 0 y MENSAJE_ERROR. Un valor que el
    formato no puede convertir propaga el error de la base. Las líneas sin fecha de un formato con
    fecha (SIN_FECHA de PRV_LEER_LINEAS_CARTOLA) no se muestran ni suman: se cuentan en
    LINEAS_SIN_FECHA.
  Última modificación: 2026-11-18 dreg - change dreg-importar-cartola-entendible: creación.
  2026-11-19 dreg - change dreg-importar-cartola-excel: líneas sin fecha fuera de la lista y contadas.
*/
DECLARE VARIABLE V_DESDE DATE;
DECLARE VARIABLE V_HASTA DATE;
DECLARE VARIABLE V_BANCO_CUENTA INTEGER;
DECLARE VARIABLE V_BANCO_FORMATO INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  SELECT C.FECHA_EXTRACTO_DESDE, C.FECHA_EXTRACTO_HASTA, CF.COD_BANCO
  FROM CONCILIACIONES_BANCARIAS C
  LEFT JOIN CUENTAS_FONDOS CF ON CF.COD_CUENTA = C.COD_CUENTA_FONDO
  WHERE C.COD_CONCILIACION_BANCARIA = :P_COD_CONCILIACION
  INTO :V_DESDE, :V_HASTA, :V_BANCO_CUENTA;

  SELECT F.COD_BANCO
  FROM FORMATOS_CARTOLAS_BANCOS F
  WHERE F.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO
  INTO :V_BANCO_FORMATO;

  BANCO_DISTINTO = IIF(:V_BANCO_FORMATO IS NOT NULL AND :V_BANCO_CUENTA IS NOT NULL
    AND :V_BANCO_FORMATO <> :V_BANCO_CUENTA, 1, 0);

  SELECT COALESCE(SUM(IIF(L.SIN_FECHA = 1, 0, 1)), 0),
    COALESCE(SUM(IIF(L.SIN_FECHA = 1, 0, L.HABER)), 0),
    COALESCE(SUM(IIF(L.SIN_FECHA = 1, 0, L.DEBE)), 0),
    COALESCE(SUM(IIF(L.FECHA < :V_DESDE OR L.FECHA > :V_HASTA, 1, 0)), 0),
    COALESCE(SUM(L.SIN_FECHA), 0)
  FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
  INTO :TOTAL_LINEAS, :TOTAL_DEBITOS, :TOTAL_CREDITOS, :LINEAS_FUERA_PERIODO, :LINEAS_SIN_FECHA;

  IF (:TOTAL_LINEAS = 0) THEN
  BEGIN
    RESULTADO = 0;
    IF (:LINEAS_SIN_FECHA > 0) THEN
      MENSAJE_ERROR = 'Con este formato ninguna línea del archivo tiene fecha (' || :LINEAS_SIN_FECHA || ' sin fecha). Revise la columna de la fecha y las líneas de encabezado a saltar del formato.';
    ELSE
      MENSAJE_ERROR = 'Con este formato no se leyó ningún movimiento del archivo. Revise las líneas de encabezado a saltar y el separador de columnas del formato.';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT FIRST 20 L.NRO_LINEA, L.FECHA, L.CONCEPTO, L.HABER, L.DEBE, L.COD_MOVIMIENTO_BANCO
    FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
    WHERE L.SIN_FECHA = 0
    INTO :NRO_LINEA, :FECHA, :CONCEPTO, :DEBITO, :CREDITO, :COD_MOVIMIENTO_BANCO
  DO
  BEGIN
    FUERA_PERIODO = IIF(:FECHA < :V_DESDE OR :FECHA > :V_HASTA, 1, 0);
    SUSPEND;
  END
END^

SET TERM ; ^

COMMIT;


-- =====================================================================================
-- VERIFICACIÓN PREVIA (paso 0: correr ANTES del script; si algo no da, no seguir)
-- =====================================================================================
-- Procedures auxiliares que usa 01, con su cantidad de parámetros de entrada. Tienen que dar
-- SPLIT_STRING3 2, SPLIT_STRING_DELIMITADOR 3, PROC_LIMPIAR_NUMERO 4 y PROC_FECHA_STR_TO_DATE 3
-- (PROC_LIMPIAR_CARACTERES_CONTROL 1 puede faltar: lo crea el paso 00 de este script). Si falta otro
-- o cambia su cantidad de parámetros, no correr el script y avisar:
-- SELECT TRIM(P.RDB$PROCEDURE_NAME) AS NOMBRE,
--        (SELECT COUNT(*) FROM RDB$PROCEDURE_PARAMETERS X
--          WHERE X.RDB$PROCEDURE_NAME = P.RDB$PROCEDURE_NAME AND X.RDB$PARAMETER_TYPE = 0) AS ENTRADAS
--   FROM RDB$PROCEDURES P
--  WHERE P.RDB$PROCEDURE_NAME IN ('SPLIT_STRING3', 'SPLIT_STRING_DELIMITADOR',
--        'PROC_LIMPIAR_CARACTERES_CONTROL', 'PROC_LIMPIAR_NUMERO', 'PROC_FECHA_STR_TO_DATE');
--
-- Columnas de formatos del script de formatos_cartolas_bancos.sql (3 filas: NUMERO_COLUMNA,
-- VALOR_DEBE, VALOR_HABER) y ninguna fila de detalle sin NUMERO_COLUMNA (SIN_COLUMNA = 0):
-- SELECT TRIM(F.RDB$FIELD_NAME) AS CAMPO FROM RDB$RELATION_FIELDS F
--  WHERE F.RDB$RELATION_NAME = 'DET_FORMATOS_CARTOLAS_BANCOS'
--    AND F.RDB$FIELD_NAME IN ('NUMERO_COLUMNA', 'VALOR_DEBE', 'VALOR_HABER');
-- SELECT COUNT(*) AS SIN_COLUMNA FROM DET_FORMATOS_CARTOLAS_BANCOS D WHERE D.NUMERO_COLUMNA IS NULL;
--
-- Columnas que graba 02 (CARTOLAS_BANCOS 30, SEMI_CARTOLAS_BANCOS 31):
-- SELECT TRIM(F.RDB$RELATION_NAME) AS TABLA, COUNT(*) AS COLUMNAS FROM RDB$RELATION_FIELDS F
--  WHERE F.RDB$RELATION_NAME IN ('CARTOLAS_BANCOS', 'SEMI_CARTOLAS_BANCOS')
--    AND F.RDB$FIELD_NAME IN ('COD_CARTOLA_BANCO', 'COD_CARTOLA_IMPORTADA', 'COD_CONCILIACION_BANCARIA',
--        'FECHA', 'DEBE', 'HABER', 'CONCEPTO', 'NRO_COMPROBANTE', 'NRO_CHEQUE', 'NRO_CUPON', 'COD_INTERNO',
--        'CODIGO_BANCO', 'CUENTA_CORRIENTE', 'FOLIO_CARTOLA', 'CODIGO_OFICINA', 'FILLER', 'TIPO_MOVIMIENTO',
--        'SERIAL', 'CODIGO_SUCURSAL', 'NUMERO_FOLIO', 'GLOSA', 'MARCA_DOCUMENTO', 'NUMERO_DOCUMENTO',
--        'NOMBRE_SUCURSAL', 'CODIGO_GLOSA', 'COD_MOVIMIENTO_BANCO', 'SALDO_INICIAL', 'NRO_CARTOLA',
--        'CIUDAD', 'SALDO', 'ESTADO')
--  GROUP BY 1;


-- =====================================================================================
-- VERIFICACIÓN (correr a mano después del script)
-- =====================================================================================
-- Los tres procedures, con sus salidas nuevas (3 filas):
-- SELECT TRIM(P.RDB$PROCEDURE_NAME) AS NOMBRE,
--        (SELECT COUNT(*) FROM RDB$PROCEDURE_PARAMETERS X
--          WHERE X.RDB$PROCEDURE_NAME = P.RDB$PROCEDURE_NAME AND X.RDB$PARAMETER_TYPE = 1) AS SALIDAS
--   FROM RDB$PROCEDURES P
--  WHERE P.RDB$PROCEDURE_NAME IN ('PRV_LEER_LINEAS_CARTOLA', 'PROC_IMPORT_CARTOLA',
--        'PROC_LIST_VISTA_PREVIA_CARTOLA');
--   -- PRV_LEER_LINEAS_CARTOLA 28, PROC_IMPORT_CARTOLA 6, PROC_LIST_VISTA_PREVIA_CARTOLA 15
--
-- Vista previa sin grabar, con un formato y un período abierto cualquiera de testing (reemplazar
-- <formato> y <periodo>). Con un texto que no se puede leer tiene que devolver RESULTADO = 0 y el
-- mensaje "Con este formato no se leyó ningún movimiento del archivo...":
-- SELECT P.RESULTADO, P.MENSAJE_ERROR, P.TOTAL_LINEAS, P.LINEAS_SIN_FECHA
--   FROM PROC_LIST_VISTA_PREVIA_CARTOLA(<formato>, 'texto sin formato', <periodo>) P;
--
-- Webservices (después de bajar el formulario): 2 filas, cada una vinculada a 1111210215.
-- SELECT M.COD_METODO_WEBSERVICE, M.NOMBRE,
--        (SELECT COUNT(*) FROM PROC_SIST_METODOS_WEBSERVICES S WHERE S.COD_METODO_WEBSERVICE = M.COD_METODO_WEBSERVICE
--            AND S.COD_PROCESO_SISTEMA = 1111210215) AS VINCULO_FORM
--   FROM METODOS_WEBSERVICES M
--  WHERE M.NOMBRE IN ('PROC_LIST_VISTA_PREVIA_CARTOLA', 'PROC_GET_FOR_CART_BANC_X_BANCO');
--
-- Función Externa (después de bajarla del VCS y reiniciar el webservice): 1 fila activa.
-- SELECT F.COD_FUNCION_EXTERNA, F.NOMBRE, F.ACTIVO FROM FUNCIONES_EXTERNAS F
--  WHERE F.NOMBRE = 'LEER_EXCEL_CARTOLA' ORDER BY F.COD_MODIFICACION DESC ROWS 1;
--
-- Prueba en pantalla: en abm/ImportarCartola elegir cuenta, período abierto, formato y archivo →
-- "Vista previa" (no graba) → "Importar" (graba y avisa cuántos movimientos y totales).


-- =====================================================================================
-- REVERSIÓN (solo si hay que volver atrás; en este orden)
-- =====================================================================================
-- 1. Volver a crear PROC_IMPORT_CARTOLA con el DDL respaldado antes de correr el script.
--    (Ojo: la pantalla nueva espera las salidas nuevas; revertir junto con el formulario.)
-- 2. DROP PROCEDURE PROC_LIST_VISTA_PREVIA_CARTOLA;
-- 3. DROP PROCEDURE PRV_LEER_LINEAS_CARTOLA;
-- 3b. DROP PROCEDURE PRV_VALIDAR_FECHA_LINEA;
-- 3c. DROP EXCEPTION EX_CARTOLA_FECHA_INVALIDA;
-- 4. DROP PROCEDURE PROC_LIMPIAR_CARACTERES_CONTROL;
-- COMMIT;
