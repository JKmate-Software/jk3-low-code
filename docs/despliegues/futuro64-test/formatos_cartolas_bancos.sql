-- =====================================================================================
-- Despliegue en FUTURO (testing): ABM de formatos de cartola (abm/formatos_cartolas_bancos)
-- Base destino: 192.168.101.118:C:\JAKEMATE\BASE\FUTURO6420260907.FDB (alias futuro64-test)
-- NO correr en produccion (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) sin probarlo antes en testing.
-- Origen: DESARROLLO. Change dreg-formatos-cartola-abm-entendible (paso 1) mas la base previa del ABM
--   que DESARROLLO ya tenia y FUTURO no (columnas VALOR_DEBE/VALOR_HABER y lista de destinos).
-- Armado: 2026-11-18. Lo corre el desarrollador a mano (SQLHammer); no se registra en db-scripts/aplicados.
-- Codificacion del archivo: UTF-8, con los acentos escritos tal cual (mismo texto que DESARROLLO).
--   En SQLHammer conectar con charset ISO8859_1 (el de la base) o UTF8, nunca NONE.
--   Despues de correrlo, el "Control de acentos" de la verificacion confirma que llegaron bien.
--
-- Orden (de arriba hacia abajo):
--   01  ALTER TABLE DET_FORMATOS_CARTOLAS_BANCOS: agrega VALOR_DEBE y VALOR_HABER (VARCHAR(20)).
--       No es reejecutable: si las columnas ya existen, falla; en ese caso saltear el 01.
--   02  PROC_LIST_CAMPOS_REF_CARTOLA (nuevo en FUTURO): 26 destinos con descripcion y tipo de dato.
--   03  PROC_LIST_FMT_FECHA_CARTOLA (nuevo): los 6 ordenes de fecha con ejemplo.
--   04  PROC_VAL_FORMATO_CARTOLA (nuevo): validacion del formato al guardar. Usa el 02 y
--       SPLIT_STRING3 / SPLIT_STRING_DELIMITADOR (ya existen en FUTURO, misma firma que DESARROLLO).
--   05  Migracion de datos: NUMERO_COLUMNA = ORDEN en las filas sin columna (78 filas, 16 formatos,
--       todas con NUMERO_COLUMNA NULL al 2026-11-18). El import de FUTURO lee la columna del archivo
--       desde ORDEN; sin esto la validacion nueva rechaza guardar los formatos existentes.
--   Del 02 al 05 son reejecutables.
--
-- Queda fuera de este script:
--   - Estructura del formulario, eventos y webservices: los baja el desarrollador. Los webservices
--     PROC_LIST_CAMPOS_REF_CARTOLA (111741977) y PROC_VAL_FORMATO_CARTOLA (111741996) ya existen en testing.
--   - PROC_IMPORT_CARTOLA: FUTURO sigue con su version, que lee la columna del archivo desde ORDEN
--     ("Fila" en el ABM) y no usa VALOR_DEBE/VALOR_HABER. Hasta pasar la version de DESARROLLO
--     (pasos 2 y 4 del plan), cambiar "Columna del archivo" no afecta el import y el caso
--     "importe + columna de tipo" no funciona.
--
-- Verificacion y reversion: al final del archivo, comentadas.
-- =====================================================================================


-- -------------------------------------------------------------------------------------
-- 01 - ALTER TABLE DET_FORMATOS_CARTOLAS_BANCOS (VALOR_DEBE / VALOR_HABER)
-- Igual que en DESARROLLO: VARCHAR(20), sin NOT NULL ni default. Los usa la grilla del ABM
-- ("Codigo de credito (abono)" / "Codigo de debito (cargo)").
-- Inverso: ALTER TABLE DET_FORMATOS_CARTOLAS_BANCOS DROP VALOR_DEBE, DROP VALOR_HABER;
-- -------------------------------------------------------------------------------------
ALTER TABLE DET_FORMATOS_CARTOLAS_BANCOS
  ADD VALOR_DEBE VARCHAR(20),
  ADD VALOR_HABER VARCHAR(20);

COMMIT;


-- -------------------------------------------------------------------------------------
-- 02 - PROC_LIST_CAMPOS_REF_CARTOLA (nuevo en FUTURO)
-- Destinos validos de CAMPO_REFERENCIA, con descripcion en el idioma del banco y tipo de dato
-- (los valores de TIPO_DATO coinciden con PROC_GET_DOMINIO('TIPO_DATO') de FUTURO).
-- Inverso: DROP PROCEDURE PROC_LIST_CAMPOS_REF_CARTOLA; (antes, el 04)
-- -------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_CAMPOS_REF_CARTOLA
RETURNS (
    CAMPO_REFERENCIA VARCHAR(30),
    DESCRIPCION VARCHAR(100),
    TIPO_DATO VARCHAR(8)
)
AS
/*
  Nombre: PROC_LIST_CAMPOS_REF_CARTOLA
  Descripción: Destinos que admite CAMPO_REFERENCIA en los formatos de cartolas bancarias
    (DET_FORMATOS_CARTOLAS_BANCOS), con una descripción en el idioma del banco (DEBE = débito,
    HABER = crédito) y el TIPO_DATO que corresponde a cada uno. Alimenta los combos
    CAMPO_REFERENCIA y CAMPO_REFERENCIA_NEGATIVO de abm/formatos_cartolas_bancos y la validación
    PROC_VAL_FORMATO_CARTOLA. Si se agrega un destino a PROC_IMPORT_CARTOLA, agregarlo también acá.
    "No llega a la conciliación" = PROC_IMPORT_CARTOLA lo guarda en SEMI_CARTOLAS_BANCOS pero no lo
    copia a CARTOLAS_BANCOS.
  Última modificación: 2026-11-18 dreg - change dreg-formatos-cartola-abm-entendible: agrega
    DESCRIPCION y TIPO_DATO, ordena por uso y deja de listar destinos que PROC_IMPORT_CARTOLA pisa o
    ignora. 2026-11-04 AMO - Tarea #D-6617: creación.
*/
BEGIN
  CAMPO_REFERENCIA = 'FECHA';                DESCRIPCION = 'Fecha del movimiento (obligatoria)';                                TIPO_DATO = 'Fecha';    SUSPEND;
  CAMPO_REFERENCIA = 'CONCEPTO';             DESCRIPCION = 'Descripción del movimiento';                                        TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'DEBE';                 DESCRIPCION = 'Débito / cargo del banco: sale dinero de la cuenta';                TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'HABER';                DESCRIPCION = 'Crédito / abono del banco: entra dinero a la cuenta';               TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'COD_MOVIMIENTO_BANCO'; DESCRIPCION = 'Nº de operación del banco (se usa para conciliar)';                 TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'TIPO_MOVIMIENTO';      DESCRIPCION = 'Indica con un código si el movimiento es débito o crédito';         TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'SERIAL';               DESCRIPCION = 'Nº de documento o cheque (se muestra en la conciliación)';         TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CUENTA_CORRIENTE';     DESCRIPCION = 'Nº de cuenta del banco';                                            TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_SUCURSAL';      DESCRIPCION = 'Código numérico de sucursal';                                       TIPO_DATO = 'Entero';   SUSPEND;
  CAMPO_REFERENCIA = 'NUMERO_FOLIO';         DESCRIPCION = 'Nº de folio de la cartola';                                         TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_BANCO';         DESCRIPCION = 'Código del banco';                                                  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'SALDO';                DESCRIPCION = 'Saldo después del movimiento (no llega a la conciliación)';        TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'SALDO_INICIAL';        DESCRIPCION = 'Saldo inicial (no llega a la conciliación)';                       TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'NRO_COMPROBANTE';      DESCRIPCION = 'Nº de comprobante (no llega a la conciliación)';                   TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NRO_CHEQUE';           DESCRIPCION = 'Nº de cheque (no llega a la conciliación; usar Nº de operación)';  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NRO_CUPON';            DESCRIPCION = 'Nº de cupón (no llega a la conciliación)';                          TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NUMERO_DOCUMENTO';     DESCRIPCION = 'Nº de documento (no llega a la conciliación)';                     TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'MARCA_DOCUMENTO';      DESCRIPCION = 'Marca de documento (no llega a la conciliación)';                  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'COD_INTERNO';          DESCRIPCION = 'Código interno numérico (no llega a la conciliación)';             TIPO_DATO = 'Entero';   SUSPEND;
  CAMPO_REFERENCIA = 'GLOSA';                DESCRIPCION = 'Glosa (no llega a la conciliación; usar Descripción)';             TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_GLOSA';         DESCRIPCION = 'Código de glosa (no llega a la conciliación)';                     TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NOMBRE_SUCURSAL';      DESCRIPCION = 'Nombre de sucursal (no llega a la conciliación)';                  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_OFICINA';       DESCRIPCION = 'Código de oficina (no llega a la conciliación)';                   TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'FOLIO_CARTOLA';        DESCRIPCION = 'Folio de la cartola (no llega a la conciliación)';                 TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CIUDAD';               DESCRIPCION = 'Ciudad (no llega a la conciliación)';                               TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'FILLER';               DESCRIPCION = 'Relleno sin uso (no llega a la conciliación)';                     TIPO_DATO = 'Caracter'; SUSPEND;
END^

SET TERM ; ^

-- -------------------------------------------------------------------------------------
-- 03 - PROC_LIST_FMT_FECHA_CARTOLA (nuevo)
-- Inverso: DROP PROCEDURE PROC_LIST_FMT_FECHA_CARTOLA;
-- -------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_FMT_FECHA_CARTOLA
RETURNS (
    CODIGO VARCHAR(3),
    DESCRIPCION VARCHAR(40)
)
AS
/*
  Nombre: PROC_LIST_FMT_FECHA_CARTOLA
  Descripción: Órdenes de fecha que admite DET_FORMATOS_CARTOLAS_BANCOS.FORMATO_FECHA (mismos valores
    que su CHECK), con un ejemplo de la fecha 5 de enero de 2026. Alimenta el combo FORMATO_FECHA de
    abm/formatos_cartolas_bancos.
  Última modificación: 2026-11-18 dreg - change dreg-formatos-cartola-abm-entendible: creación.
*/
BEGIN
  CODIGO = 'DMA'; DESCRIPCION = 'DMA · día/mes/año (05/01/2026)'; SUSPEND;
  CODIGO = 'DAM'; DESCRIPCION = 'DAM · día/año/mes (05/2026/01)'; SUSPEND;
  CODIGO = 'MDA'; DESCRIPCION = 'MDA · mes/día/año (01/05/2026)'; SUSPEND;
  CODIGO = 'MAD'; DESCRIPCION = 'MAD · mes/año/día (01/2026/05)'; SUSPEND;
  CODIGO = 'ADM'; DESCRIPCION = 'ADM · año/día/mes (2026/05/01)'; SUSPEND;
  CODIGO = 'AMD'; DESCRIPCION = 'AMD · año/mes/día (2026/01/05)'; SUSPEND;
END^

SET TERM ; ^

-- -------------------------------------------------------------------------------------
-- 04 - PROC_VAL_FORMATO_CARTOLA (nuevo)
-- Inverso: DROP PROCEDURE PROC_VAL_FORMATO_CARTOLA;
-- -------------------------------------------------------------------------------------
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

COMMIT;


-- -------------------------------------------------------------------------------------
-- 05 - Migracion: NUMERO_COLUMNA = ORDEN
-- No toca el import de FUTURO (lee ORDEN). Deja "Columna del archivo" igual a "Fila" en cada formato.
-- Los CHECK de la tabla (CHECK_1847/1848) son sobre FORMATO_FECHA: no afectan este UPDATE.
-- Inverso: UPDATE DET_FORMATOS_CARTOLAS_BANCOS SET NUMERO_COLUMNA = NULL;
--   (al 2026-11-18 las 78 filas tenian NUMERO_COLUMNA NULL; vale solo si nadie edito formatos despues)
-- -------------------------------------------------------------------------------------
UPDATE DET_FORMATOS_CARTOLAS_BANCOS
SET NUMERO_COLUMNA = ORDEN
WHERE NUMERO_COLUMNA IS NULL OR NUMERO_COLUMNA = 0;

COMMIT;


-- =====================================================================================
-- VERIFICACION (correr a mano despues del script)
-- =====================================================================================
-- Control de acentos: tiene que dar 26. Si da menos o tira error de truncamiento, los acentos
-- llegaron mal (revisar el charset de la conexion de SQLHammer y volver a correr del 02 al 04).
-- SELECT COUNT(*) FROM PROC_LIST_CAMPOS_REF_CARTOLA P
--   JOIN PROC_GET_DOMINIO('TIPO_DATO') D ON D.CADENA = P.TIPO_DATO;          -- 26
--
-- SELECT * FROM PROC_LIST_FMT_FECHA_CARTOLA;                                -- 6 filas
-- SELECT COUNT(*) FROM DET_FORMATOS_CARTOLAS_BANCOS
--  WHERE NUMERO_COLUMNA IS NULL OR NUMERO_COLUMNA = 0;                     -- 0
--
-- Validacion de un formato correcto (fecha en col. 1, debito en col. 4, credito en col. 5): RESULTADO = 1
-- SELECT V.RESULTADO, V.MENSAJE_ERROR
--   FROM PROC_VAL_FORMATO_CARTOLA(1, ';', '1|FECHA||/|||' || ASCII_CHAR(10) || '4|DEBE|||,||' || ASCII_CHAR(10) || '5|HABER|||,||') V;
--
-- Como quedarian los formatos existentes al volver a guardarlos desde el ABM.
-- Al 2026-11-18 se esperan rechazados solo los formatos 10, 11 y 13 (no tienen banco).
-- SELECT F.COD_FORMATO_CARTOLA_BANCO, F.FORMATO, V.RESULTADO, V.MENSAJE_ERROR
--   FROM FORMATOS_CARTOLAS_BANCOS F
--   LEFT JOIN PROC_VAL_FORMATO_CARTOLA(F.COD_BANCO, F.CARACTER_SEPARADOR,
--     (SELECT LIST(COALESCE(CAST(D.NUMERO_COLUMNA AS VARCHAR(10)), '') || '|' || COALESCE(D.CAMPO_REFERENCIA, '')
--        || '|' || COALESCE(D.CAMPO_REFERENCIA_NEGATIVO, '') || '|' || COALESCE(D.SEPARADOR_FECHA, '')
--        || '|' || COALESCE(D.SEPARADOR_DECIMAL, '') || '|' || COALESCE(D.VALOR_DEBE, '')
--        || '|' || COALESCE(D.VALOR_HABER, ''), ASCII_CHAR(10))
--        FROM DET_FORMATOS_CARTOLAS_BANCOS D
--       WHERE D.COD_FORMATO_CARTOLA_BANCO = F.COD_FORMATO_CARTOLA_BANCO)) V ON 1 = 1
--  ORDER BY F.COD_FORMATO_CARTOLA_BANCO;


-- =====================================================================================
-- REVERSION (solo si hay que volver atras; en este orden)
-- =====================================================================================
-- DROP PROCEDURE PROC_VAL_FORMATO_CARTOLA;
-- DROP PROCEDURE PROC_LIST_FMT_FECHA_CARTOLA;
-- DROP PROCEDURE PROC_LIST_CAMPOS_REF_CARTOLA;
-- UPDATE DET_FORMATOS_CARTOLAS_BANCOS SET NUMERO_COLUMNA = NULL;
-- ALTER TABLE DET_FORMATOS_CARTOLAS_BANCOS DROP VALOR_DEBE, DROP VALOR_HABER;
-- COMMIT;
-- Si el formulario nuevo ya esta bajado, revertir esto lo deja sin combos ni validacion.
