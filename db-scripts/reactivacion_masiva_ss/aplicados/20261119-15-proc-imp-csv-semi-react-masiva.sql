-- Change: dm-ticket-75335-reactivacion-contacto | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Change: dm-ticket-75335-reactivacion-contacto | Ticket #75335
-- Nueva version de PROC_IMP_CSV_SEMI_REACT_MASIVA (vigente: aplicados/20261113-06): ademas de ESTREACORI/ESTREACDES,
-- valida que la macro CATM_REACM tenga una categoria existente en CAT_MENSAJE; si no, RESULTADO = 0 y no analiza.
-- Misma firma. Lo invoca el formulario abm/reactivacion_masiva_ss (webservice del mismo nombre).
-- Requiere 14 aplicado.
-- Rollback: rollback/15-proc-imp-csv-semi-react-masiva-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_IMP_CSV_SEMI_REACT_MASIVA (
    P_COD_USUARIO INTEGER,
    P_COD_CONTRATO_SS INTEGER,
    P_TIPO_IDENTIFICACION VARCHAR(10),
    P_CSV BLOB SUB_TYPE 1 SEGMENT SIZE 80
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    FILTRO INTEGER,
    CANT_FILAS INTEGER,
    CANT_ERRORES INTEGER
)
AS
/*
  Nombre: PROC_IMP_CSV_SEMI_REACT_MASIVA
  Descripcion: analiza el CSV de reactivacion masiva de solicitudes de un contrato. Devuelve el FILTRO con el que
    se consultan las filas (PROC_GET_SEMI_REACT_MASIVA) y se procesan (PROC_SET_REACTIVACION_MASIVA).
    Los errores de cada fila quedan en SEMI_REACTIVACION_MASIVA.ERRORES; RESULTADO = 0 solo ante un error
    general (parametros, macros ESTREACORI/ESTREACDES/CATM_REACM sin configurar, archivo vacio).
  Ultima modificacion: 2026-11-19 - ticket 75335 (validacion de la macro CATM_REACM).
*/
DECLARE VARIABLE V_ESTADOS_ORIGEN VARCHAR(200);
DECLARE VARIABLE V_ESTADO_DESTINO INTEGER;
DECLARE VARIABLE V_COD_CATEGORIA INTEGER;
DECLARE VARIABLE V_NRO_LINEA INTEGER;
DECLARE VARIABLE V_LINEA BLOB SUB_TYPE 1 SEGMENT SIZE 80;
DECLARE VARIABLE V_TEXTO VARCHAR(1000);
DECLARE VARIABLE V_POS INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  FILTRO = NULL;
  CANT_FILAS = 0;
  CANT_ERRORES = 0;

  IF (:P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el usuario.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM CONTRATOS_SS C WHERE C.COD_CONTRATO_SS = :P_COD_CONTRATO_SS)) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe seleccionar un contrato válido.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPO_IDENTIFICACION IS DISTINCT FROM 'CEDULA' AND :P_TIPO_IDENTIFICACION IS DISTINCT FROM 'SOLICITUD') THEN
  BEGIN
    MENSAJE_ERROR = 'El tipo de identificación debe ser CEDULA o SOLICITUD.';
    SUSPEND;
    EXIT;
  END

  SELECT REPLACE(TRIM(G.VALOR_CARACTER), ' ', '')
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACORI'
  INTO :V_ESTADOS_ORIGEN;

  IF (COALESCE(:V_ESTADOS_ORIGEN, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'No están configurados los estados de baja reactivables (macro ESTREACORI).';
    SUSPEND;
    EXIT;
  END
  V_ESTADOS_ORIGEN = ',' || :V_ESTADOS_ORIGEN || ',';

  SELECT CAST(G.VALOR_NUMERICO AS INTEGER)
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACDES'
  INTO :V_ESTADO_DESTINO;

  IF (NOT EXISTS (SELECT 1 FROM ESTADOS_DEUDAS E
                  WHERE E.COD_ESTADO_DEUDA = :V_ESTADO_DESTINO AND E.ACTIVA = 1)) THEN
  BEGIN
    MENSAJE_ERROR = 'No está configurado el estado de la solicitud reactivada (macro ESTREACDES) '
                    || 'o no es un estado activo.';
    SUSPEND;
    EXIT;
  END

  SELECT G.VALOR_ENTERO
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'CATM_REACM'
  INTO :V_COD_CATEGORIA;

  IF (NOT EXISTS (SELECT 1 FROM CAT_MENSAJE M WHERE M.COD_CATEGORIA_MENSAJE = :V_COD_CATEGORIA)) THEN
  BEGIN
    MENSAJE_ERROR = 'No está configurada la categoría de mensaje de la reactivación masiva (macro CATM_REACM) '
                    || 'o no existe.';
    SUSPEND;
    EXIT;
  END

  SELECT CODIGO FROM PROC_GENERAR_FILTRO INTO :FILTRO;

  EXECUTE PROCEDURE PRV_DEL_SEMI_REACT_MASIVA(:FILTRO);

  V_NRO_LINEA = 0;
  FOR
    SELECT PART
    FROM SPLIT_STRING2(:P_CSV, ASCII_CHAR(10))
    INTO :V_LINEA
  DO
  BEGIN
    V_NRO_LINEA = :V_NRO_LINEA + 1;

    IF (:V_NRO_LINEA > 1) THEN
    BEGIN
      V_TEXTO = TRIM(REPLACE(SUBSTRING(:V_LINEA FROM 1 FOR 1000), ASCII_CHAR(13), ''));

      V_POS = POSITION(';' IN :V_TEXTO);
      IF (:V_POS = 0) THEN
        V_POS = POSITION(',' IN :V_TEXTO);
      IF (:V_POS > 0) THEN
        V_TEXTO = SUBSTRING(:V_TEXTO FROM 1 FOR :V_POS - 1);

      V_TEXTO = TRIM(REPLACE(REPLACE(:V_TEXTO, '"', ''), '''', ''));

      IF (:V_TEXTO <> '') THEN
      BEGIN
        INSERT INTO SEMI_REACTIVACION_MASIVA (FILTRO, NRO_FILA, VALOR)
        VALUES (:FILTRO, :V_NRO_LINEA, SUBSTRING(:V_TEXTO FROM 1 FOR 50));

        CANT_FILAS = :CANT_FILAS + 1;
      END
    END
  END

  IF (:CANT_FILAS = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El archivo no tiene filas para analizar (la primera línea es el encabezado).';
    FILTRO = NULL;
    SUSPEND;
    EXIT;
  END

  EXECUTE PROCEDURE PRV_VAL_SEMI_REACT_MASIVA(:FILTRO, :P_COD_CONTRATO_SS, :P_TIPO_IDENTIFICACION, :V_ESTADOS_ORIGEN);

  SELECT COUNT(*)
  FROM SEMI_REACTIVACION_MASIVA S
  WHERE S.FILTRO = :FILTRO
    AND COALESCE(S.ERRORES, '') <> ''
  INTO :CANT_ERRORES;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
