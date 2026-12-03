-- Change: fl-ticket-75613-generar-codigo-cupon-zunda | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
-- Change: fl-ticket-75613-generar-codigo-cupon-zunda | Tarea JKmate #7111 | Ticket JKmate #75613
-- Formulario: abm/linksCuponesPagoZunda (1125813949)
-- Objetos nuevos: PROC_GET_CONF_COD_VALID_ZUNDA, PROC_GEN_COD_VALID_CUPON_ZUNDA
-- Inverso (rollback):
--   DROP PROCEDURE PROC_GEN_COD_VALID_CUPON_ZUNDA;
--   DROP PROCEDURE PROC_GET_CONF_COD_VALID_ZUNDA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CONF_COD_VALID_ZUNDA (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    COD_CONFIGURACION INTEGER,
    TITULAR VARCHAR(100),
    TIENE_CODIGO SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GET_CONF_COD_VALID_ZUNDA
  Descripcion: Busca una solicitud (CONFIG_CUOTAS_PERIODICAS) por su codigo y devuelve el titular
               y si ya tiene CODIGO_VALIDACION (link del cupon de pago Zunda). Lo usa el
               formulario abm/linksCuponesPagoZunda antes de generar el codigo.
  Ultima modificacion: 2026-12-03
*/
BEGIN
  COD_CONFIGURACION = NULL;
  TITULAR = NULL;
  TIENE_CODIGO = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_CONFIGURACION IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Ingrese el número de solicitud.';
    SUSPEND;
    EXIT;
  END

  SELECT C.COD_CONFIGURACION,
         CL.NOMBRE,
         IIF(C.CODIGO_VALIDACION IS NULL OR TRIM(C.CODIGO_VALIDACION) = '', 0, 1)
    FROM CONFIG_CUOTAS_PERIODICAS C
    LEFT JOIN CLIENTES CL
      ON CL.COD_CLIENTE = C.COD_CLIENTE
   WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION
    INTO :COD_CONFIGURACION, :TITULAR, :TIENE_CODIGO;

  IF (COD_CONFIGURACION IS NULL) THEN
  BEGIN
    TIENE_CODIGO = 0;
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe la solicitud ' || P_COD_CONFIGURACION || '.';
  END

  SUSPEND;
END^

CREATE OR ALTER PROCEDURE PROC_GEN_COD_VALID_CUPON_ZUNDA (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GEN_COD_VALID_CUPON_ZUNDA
  Descripcion: Genera el CODIGO_VALIDACION (UUID de 36 caracteres) de una solicitud que todavia no
               lo tiene, para armar el link del cupon de pago Zunda. Nunca reemplaza un codigo
               existente: el UPDATE esta condicionado a codigo vacio y, si no actualiza ninguna
               fila (otro usuario lo genero antes), devuelve RESULTADO = 0.
  Ultima modificacion: 2026-12-03
*/
DECLARE VARIABLE V_EXISTE SMALLINT;
DECLARE VARIABLE V_CODIGO_ACTUAL VARCHAR(36);
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_CONFIGURACION IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Ingrese el número de solicitud.';
    SUSPEND;
    EXIT;
  END

  V_EXISTE = 0;
  SELECT 1, C.CODIGO_VALIDACION
    FROM CONFIG_CUOTAS_PERIODICAS C
   WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION
    INTO :V_EXISTE, :V_CODIGO_ACTUAL;

  IF (V_EXISTE = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe la solicitud ' || P_COD_CONFIGURACION || '.';
    SUSPEND;
    EXIT;
  END

  IF (V_CODIGO_ACTUAL IS NOT NULL AND TRIM(V_CODIGO_ACTUAL) <> '') THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'La solicitud ' || P_COD_CONFIGURACION || ' ya tiene código generado.';
    SUSPEND;
    EXIT;
  END

  UPDATE CONFIG_CUOTAS_PERIODICAS
     SET CODIGO_VALIDACION = UUID_TO_CHAR(GEN_UUID())
   WHERE COD_CONFIGURACION = :P_COD_CONFIGURACION
     AND (CODIGO_VALIDACION IS NULL OR TRIM(CODIGO_VALIDACION) = '');

  IF (ROW_COUNT = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'La solicitud ' || P_COD_CONFIGURACION || ' ya tiene código generado.';
  END

  SUSPEND;
END^

SET TERM ; ^
