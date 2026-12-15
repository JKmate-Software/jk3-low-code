-- Change: pg-gen-serv-soc-futuro-ajustes | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-23
-- Change OpenSpec: pg-gen-serv-soc-futuro-ajustes (tarea JKmate #6878) | Task: 2.2
-- SP nuevo. Lo consume Generación de Servicios Sociales (111161007) vía el webservice homónimo, después
-- de PROC_SET_CONFIG_CUOTA_PER_CLI / PROC_UPDATE_CONFIG_CUO_PER_CLI cuando el usuario cambió la fecha de
-- habilitación del integrante. Requiere pg-gssf-06. Objeto nuevo. Inverso:
--   DROP PROCEDURE PROC_SET_FECHA_HAB_MANUAL_TEMP;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_FECHA_HAB_MANUAL_TEMP (
    P_COD_CLIENTE INTEGER,
    P_COD_CONFIGURACION INTEGER,
    P_ORDEN INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_SET_FECHA_HAB_MANUAL_TEMP
  Descripción: Marca la fila del integrante (P_COD_CLIENTE, P_COD_CONFIGURACION, P_ORDEN) de
    CONFIG_CUOTA_PER_CLI_TEMP con FECHA_HAB_MANUAL = 1, para que PROC_GUARDAR_TMP_CONF_TEMP no
    recalcule su FECHA_HABILITACION. Devuelve RESULTADO = 0 si faltan parámetros o la fila no existe.
  Última modificación: 2026-11-19 - change pg-gen-serv-soc-futuro-ajustes
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (:P_COD_CLIENTE IS NULL OR :P_COD_CONFIGURACION IS NULL OR :P_ORDEN IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan datos del integrante para marcar la fecha de habilitación.';
    SUSPEND;
    EXIT;
  END

  UPDATE CONFIG_CUOTA_PER_CLI_TEMP C
  SET C.FECHA_HAB_MANUAL = 1
  WHERE C.COD_CLIENTE = :P_COD_CLIENTE
    AND C.COD_CONFIGURACION = :P_COD_CONFIGURACION
    AND C.ORDEN = :P_ORDEN;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'No se encontró el integrante en la afiliación en edición.';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
