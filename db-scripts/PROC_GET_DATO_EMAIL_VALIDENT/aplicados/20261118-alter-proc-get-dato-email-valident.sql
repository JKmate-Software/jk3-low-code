-- Change: dm-email-valident-preconfig | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Objeto existente: rollback en rollback/alter-proc-get-dato-email-valident-rollback.sql
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_DATO_EMAIL_VALIDENT (
    COD_CONFIGURACION INTEGER
)
RETURNS (
    CODIGO_VALIDACION VARCHAR(60),
    CLIENTE VARCHAR(100),
    EMAIL VARCHAR(100),
    COD_CONFIG INTEGER
)
AS
/*
  Nombre: PROC_GET_DATO_EMAIL_VALIDENT
  Descripcion: Datos para enviar el codigo de validacion de identidad de una
    configuracion de cuotas periodicas. EMAIL es el de PRE_CONFIG_CLIENTE y, si
    esta nulo o en blanco, el de CLIENTES. Sin codigo de validacion o sin email
    disponible devuelve CODIGO_VALIDACION, CLIENTE y EMAIL en NULL.
  Ultima modificacion: 2026-11-18 - dm-email-valident-preconfig: toma el email de
    la preconfiguracion aunque CLIENTES.EMAIL sea nulo.
*/
BEGIN
  CODIGO_VALIDACION = NULL;
  CLIENTE = NULL;
  EMAIL = NULL;
  COD_CONFIG = :COD_CONFIGURACION;

  SELECT FIRST 1 C.CODIGO_VALIDACION, P.NOMBRE || ' ' || P.APELLIDO AS CLIENTE,
         COALESCE(NULLIF(TRIM(P.EMAIL), ''), NULLIF(TRIM(CL.EMAIL), ''))
  FROM CONFIG_CUOTAS_PERIODICAS C
  JOIN CLIENTES CL ON CL.COD_CLIENTE = C.COD_CLIENTE
  JOIN PRE_CONFIG_CLIENTE P ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.COD_CLIENTE_EXISTENTE = C.COD_CLIENTE
  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
  AND C.CODIGO_VALIDACION IS NOT NULL
  AND COALESCE(NULLIF(TRIM(P.EMAIL), ''), NULLIF(TRIM(CL.EMAIL), '')) IS NOT NULL
  INTO :CODIGO_VALIDACION, :CLIENTE, :EMAIL;

  SUSPEND;
END^

SET TERM ; ^
