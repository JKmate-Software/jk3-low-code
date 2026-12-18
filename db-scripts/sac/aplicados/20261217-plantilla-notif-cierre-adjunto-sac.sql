-- Change: dm-ticket-75773-sac-adjuntos-email-cierre | Task: 3.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Configuracion POR BASE del adjunto en la plantilla de notificacion email CIERREGESTIONSAC (cierre de
-- gestion del SAC): CAMPO_ADJUNTO = 'RUTA_ADJUNTO' y segundo parametro P_COD_ARCHIVO.
-- Solo toca esos dos puntos: NO reescribe asunto, cuerpo, intervalos ni correo, que cada base puede
-- tener personalizados (Campos de Paz los tiene).
--
-- Requisitos previos en la base destino:
--   1. Plantilla CIERREGESTIONSAC cargada (aplicados/20261029-plantilla-notif-cierre-gestion-sac.sql).
--   2. SP PROC_GET_DATOS_NOTIF_CIERRE_REC con P_COD_ARCHIVO (alterar-proc-get-datos-notif-cierre-rec-adjunto.sql).
--   3. Webservice PROC_GET_DATOS_NOTIF_CIERRE_REC con el parametro P_COD_ARCHIVO.
-- Si falta la plantilla, el bloque termina sin cambiar nada (ver SELECT de verificacion al final).
--
-- Idempotente: correrlo dos veces deja el mismo resultado. Hay que correrlo tambien en la base del
-- cliente.
-- Inverso: rollback/plantilla-notif-cierre-adjunto-sac-rollback.sql
--          (CAMPO_ADJUNTO al valor previo y borrar el parametro ORDEN = 2)

SET TERM ^ ;

EXECUTE BLOCK
AS
  DECLARE VARIABLE COD_PLAN INTEGER;
BEGIN
  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'CIERREGESTIONSAC'
  INTO :COD_PLAN;

  IF (:COD_PLAN IS NULL) THEN
    EXIT;

  -- Un archivo por email: el servicio lee la ruta local del campo RUTA_ADJUNTO del dataset.
  UPDATE PLANTILLAS_NOTIFICACIONES P
  SET P.CAMPO_ADJUNTO = 'RUTA_ADJUNTO'
  WHERE P.COD_PLANTILLA_NOTIFICACION = :COD_PLAN;

  UPDATE OR INSERT INTO PARAMS_PLANTILLAS_NOTIF (
    COD_PLANTILLA_NOTIFICACION,
    ORDEN,
    NOMBRE,
    TIPO_DATO,
    NOMBRE_PARAM_REPORTE
  ) VALUES (
    :COD_PLAN,
    2,
    'P_COD_ARCHIVO',
    'Entero',
    NULL
  )
  MATCHING (COD_PLANTILLA_NOTIFICACION, ORDEN);
END^

SET TERM ; ^

-- Verificacion: debe devolver 2 filas con CAMPO_ADJUNTO = 'RUTA_ADJUNTO' y los parametros
-- P_COD_MENSAJE_CLIENTE (ORDEN 1) y P_COD_ARCHIVO (ORDEN 2). Sin filas = faltaba la plantilla.
SELECT P.COD_PLANTILLA_NOTIFICACION, P.EVENTO, P.ACTIVO, P.CAMPO_ADJUNTO, X.ORDEN, X.NOMBRE, X.TIPO_DATO
FROM PLANTILLAS_NOTIFICACIONES P
LEFT JOIN PARAMS_PLANTILLAS_NOTIF X ON X.COD_PLANTILLA_NOTIFICACION = P.COD_PLANTILLA_NOTIFICACION
WHERE P.EVENTO = 'CIERREGESTIONSAC';
