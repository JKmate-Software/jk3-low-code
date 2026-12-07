-- Change: ap-tarea-7067-correccion-saldos-proveedores | Task: 1.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_UPD_INCONS_SALDOS_PROV;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_UPD_INCONS_SALDOS_PROV (
    P_ITEMS BLOB SUB_TYPE 1,
    P_COD_USUARIO INTEGER
)
RETURNS (
    CANT_CORREGIDAS INTEGER,
    CANT_NO_CORREGIDAS INTEGER,
    MENSAJE_NO_CORREGIDAS VARCHAR(2000),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_UPD_INCONS_SALDOS_PROV
  Descripcion: Corrige en una sola transaccion las inconsistencias seleccionadas en el formulario
               correccion_saldos_proveedores. P_ITEMS: una linea por fila, "TIPO;CLAVE" separadas
               por salto de linea (ASCII 10). Tipo 1: CLAVE = COD_SALDO_FAVOR (se borra el saldo a
               favor). Tipos 2 y 3: CLAVE = COD_CREDITO_PROVEEDOR (se rearma la cuota, una vez por
               credito). Cada clave se revalida: si ya no es inconsistente o dejo de ser corregible
               se cuenta como no corregida, con su motivo. Los errores de base se propagan.
  Ultima modificacion: 2026-12-02
*/
DECLARE VARIABLE V_TEXTO VARCHAR(32000);
DECLARE VARIABLE V_LINEA VARCHAR(100);
DECLARE VARIABLE V_POS INTEGER;
DECLARE VARIABLE V_SEP INTEGER;
DECLARE VARIABLE V_TIPO SMALLINT;
DECLARE VARIABLE V_CLAVE INTEGER;
DECLARE VARIABLE V_CREDITOS VARCHAR(32000);
DECLARE VARIABLE V_CORREGIDO SMALLINT;
DECLARE VARIABLE V_MOTIVO VARCHAR(200);
BEGIN
  CANT_CORREGIDAS = 0;
  CANT_NO_CORREGIDAS = 0;
  MENSAJE_NO_CORREGIDAS = NULL;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_USUARIO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el parametro P_COD_USUARIO.';
    SUSPEND;
    EXIT;
  END

  IF (P_ITEMS IS NULL OR CHAR_LENGTH(TRIM(P_ITEMS)) = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No hay filas seleccionadas para corregir.';
    SUSPEND;
    EXIT;
  END

  IF (CHAR_LENGTH(P_ITEMS) > 32000) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Demasiadas filas seleccionadas: corregir en tandas mas chicas.';
    SUSPEND;
    EXIT;
  END

  /* Pasada 1: validar el formato de todas las filas antes de modificar nada */
  V_TEXTO = REPLACE(CAST(P_ITEMS AS VARCHAR(32000)), ASCII_CHAR(13), '') || ASCII_CHAR(10);
  WHILE (CHAR_LENGTH(V_TEXTO) > 0) DO
  BEGIN
    V_POS = POSITION(ASCII_CHAR(10) IN V_TEXTO);
    V_LINEA = TRIM(SUBSTRING(V_TEXTO FROM 1 FOR V_POS - 1));
    V_TEXTO = SUBSTRING(V_TEXTO FROM V_POS + 1);
    IF (CHAR_LENGTH(V_LINEA) > 0) THEN
    BEGIN
      V_SEP = POSITION(';' IN V_LINEA);
      IF (V_SEP = 0 OR TRIM(SUBSTRING(V_LINEA FROM 1 FOR V_SEP - 1)) NOT IN ('1', '2', '3')) THEN
      BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Fila con formato o tipo invalido: ' || V_LINEA;
        SUSPEND;
        EXIT;
      END
    END
  END

  /* Pasada 2: aplicar */
  V_TEXTO = REPLACE(CAST(P_ITEMS AS VARCHAR(32000)), ASCII_CHAR(13), '') || ASCII_CHAR(10);
  V_CREDITOS = ',';

  WHILE (CHAR_LENGTH(V_TEXTO) > 0) DO
  BEGIN
    V_POS = POSITION(ASCII_CHAR(10) IN V_TEXTO);
    V_LINEA = TRIM(SUBSTRING(V_TEXTO FROM 1 FOR V_POS - 1));
    V_TEXTO = SUBSTRING(V_TEXTO FROM V_POS + 1);

    IF (CHAR_LENGTH(V_LINEA) > 0) THEN
    BEGIN
      V_SEP = POSITION(';' IN V_LINEA);
      V_TIPO = CAST(TRIM(SUBSTRING(V_LINEA FROM 1 FOR V_SEP - 1)) AS SMALLINT);
      V_CLAVE = CAST(TRIM(SUBSTRING(V_LINEA FROM V_SEP + 1)) AS INTEGER);
      V_CORREGIDO = NULL;
      V_MOTIVO = NULL;

      IF (V_TIPO = 1) THEN
        EXECUTE PROCEDURE PRV_CORR_SALDO_FAVOR_PROV(:V_CLAVE, :P_COD_USUARIO)
          RETURNING_VALUES :V_CORREGIDO, :V_MOTIVO;
      ELSE IF (V_TIPO IN (2, 3)) THEN
      BEGIN
        /* Un credito puede venir como tipo 2 y 3: se rearma una sola vez */
        IF (POSITION(',' || V_CLAVE || ',' IN V_CREDITOS) = 0) THEN
        BEGIN
          V_CREDITOS = V_CREDITOS || V_CLAVE || ',';
          EXECUTE PROCEDURE PRV_REARMAR_CUOTA_PROV(:V_CLAVE, :P_COD_USUARIO)
            RETURNING_VALUES :V_CORREGIDO, :V_MOTIVO;
        END
      END

      IF (V_CORREGIDO = 1) THEN
        CANT_CORREGIDAS = CANT_CORREGIDAS + 1;
      ELSE IF (V_CORREGIDO = 0) THEN
      BEGIN
        CANT_NO_CORREGIDAS = CANT_NO_CORREGIDAS + 1;
        MENSAJE_NO_CORREGIDAS = LEFT(COALESCE(MENSAJE_NO_CORREGIDAS || ASCII_CHAR(10), '') || V_MOTIVO, 2000);
      END
    END
  END

  SUSPEND;
END^

SET TERM ; ^
