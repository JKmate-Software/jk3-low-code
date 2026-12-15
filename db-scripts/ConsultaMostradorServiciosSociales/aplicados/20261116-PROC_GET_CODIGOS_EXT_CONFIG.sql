-- Change: dm-ticket-75388-busqueda-codigo-externo-2 | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-16
-- SP nuevo (no existe en DESARROLLO). Inverso: DROP PROCEDURE PROC_GET_CODIGOS_EXT_CONFIG;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CODIGOS_EXT_CONFIG (
  P_COD_CONFIGURACION INTEGER)
RETURNS (
  CODIGO VARCHAR(20),
  CODIGO_EXTERNO_2 VARCHAR(50),
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_GET_CODIGOS_EXT_CONFIG
  Descripción: Devuelve CODIGO y CODIGO_EXTERNO_2 (sin espacios finales) de una configuración de
    CONFIG_CUOTAS_PERIODICAS. Lo usa llenarcampos de la Consulta Mostrador Servicios Sociales para
    los controles codigoExterno y codigoExterno2. Si la configuración no existe, devuelve una fila
    con RESULTADO = 0 y los códigos en NULL.
  Última modificación: 2026-11-16 - ticket 75388
*/
BEGIN
  CODIGO = NULL;
  CODIGO_EXTERNO_2 = NULL;
  RESULTADO = 0;
  MENSAJE_ERROR = 'Configuración inexistente';

  SELECT TRIM(C.CODIGO), TRIM(C.CODIGO_EXTERNO_2), 1, NULL
  FROM CONFIG_CUOTAS_PERIODICAS C
  WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION
  INTO :CODIGO, :CODIGO_EXTERNO_2, :RESULTADO, :MENSAJE_ERROR;

  SUSPEND;
END^

SET TERM ; ^
