-- Change: pg-gen-serv-soc-futuro-ajustes | Task: 1.3 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-23
-- Change OpenSpec: pg-gen-serv-soc-futuro-ajustes (tarea JKmate #6878) | Task: 1.3
-- Sincroniza DESARROLLO con futuro-prod: SP inexistente en DESARROLLO, invocado por
-- GenerarCertificado() de Generación de Servicios Sociales (111161007). Copia literal de futuro-prod.
-- Requiere pg-gssf-01. Objeto nuevo. Inverso:
--   DROP PROCEDURE PROC_SET_US_LOG_CONFCUOPER_TEMP;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_US_LOG_CONFCUOPER_TEMP (
    PCOD_CONFIGURACION INTEGER,
    PCOD_USUARIO_LOGUEADO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE VARCHAR(250)
)
AS
BEGIN
  UPDATE CONFIG_CUOTAS_PER_TEMP
  SET COD_USUARIO_LOGUEADO = :PCOD_USUARIO_LOGUEADO
  WHERE COD_CONFIGURACION = :PCOD_CONFIGURACION;

  IF (ROW_COUNT >= 0) THEN
    RESULTADO =1;
  ELSE
  BEGIN
    RESULTADO = 0;
    MENSAJE = 'No se encuentra la Afiliacion a Ingresar';
  END
  -- implica ajuste posterior en PROC_GUARDAR_CUOPER_DE_TEMPO, realizado en Plenitud
  SUSPEND;
END^

SET TERM ; ^
