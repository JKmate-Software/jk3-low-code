-- Change: fl-encuestas-futuro-abrir-encuesta-directo | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-27
-- Change: fl-encuestas-futuro-abrir-encuesta-directo | Tarea JKmate #7002
-- Nuevo procedure (CREATE OR ALTER de un objeto que hoy no existe: no destructivo).
-- Revertir: DROP PROCEDURE PROC_GET_ENCUESTA_CONF_SERV_SEP;
-- Requiere: 01-config-encuesta-conformidad.sql (macro ENCCONFSEP). Sin ella el SP no falla: devuelve
-- RESULTADO = 0 pidiendo configurarla.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_ENCUESTA_CONF_SERV_SEP (
    P_COD_SERVICIO_SEPELIO INTEGER
)
RETURNS (
    COD_FORMULARIO INTEGER,
    MACRO VARCHAR(10),
    DESCRIPCION VARCHAR(50),
    INCLUIR_SERVICIOS_SEPELIOS SMALLINT,
    COD_FORM_HIST_SERV_SEP INTEGER,
    ES_NUEVA SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GET_ENCUESTA_CONF_SERV_SEP
  Descripcion: Devuelve la encuesta de conformidad a abrir para un servicio de sepelio, desde
               abm/encuestasConfSerFut. La plantilla sale de CONFIGURACION_GENERAL macro ENCCONFSEP.
               Si el servicio ya tiene instancias de esa plantilla en FORMULARIOS_SERV_SEPEL, devuelve
               la de mayor ORDEN (ES_NUEVA = 0); si no tiene, la crea con
               PROC_INS_FORMULARIO_SERV_SEPEL (ES_NUEVA = 1). Valida servicio y configuración con el
               contrato RESULTADO/MENSAJE_ERROR; los errores de la base se propagan.
  Ultima modificacion: 2026-11-27
*/
DECLARE VARIABLE V_EXISTE INTEGER;
DECLARE VARIABLE V_ORDEN INTEGER;
BEGIN
  COD_FORMULARIO = NULL;
  MACRO = NULL;
  DESCRIPCION = NULL;
  INCLUIR_SERVICIOS_SEPELIOS = 0;
  COD_FORM_HIST_SERV_SEP = NULL;
  ES_NUEVA = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_SERVICIO_SEPELIO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el parametro P_COD_SERVICIO_SEPELIO.';
    SUSPEND;
    EXIT;
  END

  V_EXISTE = 0;
  SELECT COUNT(*) FROM SERVICIO_SEPELIO S
  WHERE S.COD_SERVICIO_SEPELIO = :P_COD_SERVICIO_SEPELIO
  INTO :V_EXISTE;

  IF (COALESCE(V_EXISTE, 0) = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe el servicio de sepelio ' || P_COD_SERVICIO_SEPELIO || '.';
    SUSPEND;
    EXIT;
  END

  SELECT C.VALOR_ENTERO FROM CONFIGURACION_GENERAL C
  WHERE C.MACRO = 'ENCCONFSEP'
  INTO :COD_FORMULARIO;

  IF (COD_FORMULARIO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No esta configurado el formulario de la encuesta. Configurar "Formulario encuesta '
      || 'conformidad servicio" (ENCCONFSEP) en Configuracion general.';
    SUSPEND;
    EXIT;
  END

  SELECT F.MACRO, F.DESCRIPCION, COALESCE(F.INCLUIR_SERVICIOS_SEPELIOS, 0)
  FROM FORMULARIO_TEMA_ITEMS_CONFIG F
  WHERE F.COD_FORMULARIO = :COD_FORMULARIO
  INTO :MACRO, :DESCRIPCION, :INCLUIR_SERVICIOS_SEPELIOS;

  -- DESCRIPCION es NOT NULL en FORMULARIO_TEMA_ITEMS_CONFIG: si quedo nula, la plantilla no existe.
  IF (DESCRIPCION IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El formulario configurado en ENCCONFSEP (' || COD_FORMULARIO
      || ') no existe en FORMULARIO_TEMA_ITEMS_CONFIG. Revisar Configuracion general.';
    COD_FORMULARIO = NULL;
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 FS.COD_FORM_HIST_SERV_SEP
  FROM FORMULARIOS_SERV_SEPEL FS
  WHERE FS.COD_SERVICIO_SEPELIO = :P_COD_SERVICIO_SEPELIO
    AND FS.COD_FORMULARIO = :COD_FORMULARIO
    AND FS.COD_FORM_HIST_SERV_SEP IS NOT NULL
  ORDER BY FS.ORDEN DESC
  INTO :COD_FORM_HIST_SERV_SEP;

  IF (COD_FORM_HIST_SERV_SEP IS NULL) THEN
  BEGIN
    SELECT P.ORDEN, P.COD_FORM_HIST_SERV_SEP
    FROM PROC_INS_FORMULARIO_SERV_SEPEL(:COD_FORMULARIO, :P_COD_SERVICIO_SEPELIO) P
    INTO :V_ORDEN, :COD_FORM_HIST_SERV_SEP;

    ES_NUEVA = 1;
  END

  SUSPEND;
END^

SET TERM ; ^
