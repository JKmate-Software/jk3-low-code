-- Change: dm-sac-notif-email-cierre-gestion | Task: 3.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-29
-- Configuracion POR BASE de la plantilla de notificacion email CIERREGESTIONSAC (cierre de gestion
-- desde la solapa "Actualizar Gestion" de abm/sac).
--
-- Requisitos previos en la base destino:
--   1. SP PROC_GET_DATOS_NOTIF_CIERRE_REC aplicado.
--   2. Webservice PROC_GET_DATOS_NOTIF_CIERRE_REC creado.
-- Si falta el webservice, el bloque termina sin insertar nada (ver SELECT de verificacion al final).
--
-- Idempotente por EVENTO: si la plantilla ya existe, actualiza sus campos sobre el mismo
-- COD_PLANTILLA_NOTIFICACION (sirve tambien para corregir el texto). Sin codigos fijos.
-- Inverso: DELETE FROM PARAMS_PLANTILLAS_NOTIF WHERE COD_PLANTILLA_NOTIFICACION =
--            (SELECT COD_PLANTILLA_NOTIFICACION FROM PLANTILLAS_NOTIFICACIONES WHERE EVENTO = 'CIERREGESTIONSAC');
--          DELETE FROM PLANTILLAS_NOTIFICACIONES WHERE EVENTO = 'CIERREGESTIONSAC';
--          (solo si no hay EVENTOS_NOTIFICACIONES encolados con esa plantilla)

SET TERM ^ ;

EXECUTE BLOCK
AS
  DECLARE VARIABLE COD_WS   INTEGER;
  DECLARE VARIABLE COD_PLAN INTEGER;
BEGIN
  SELECT FIRST 1 W.COD_METODO_WEBSERVICE
  FROM METODOS_WEBSERVICES W
  WHERE W.NOMBRE = 'PROC_GET_DATOS_NOTIF_CIERRE_REC'
  INTO :COD_WS;

  IF (:COD_WS IS NULL) THEN
    EXIT;

  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'CIERREGESTIONSAC'
  INTO :COD_PLAN;

  IF (:COD_PLAN IS NULL) THEN
  BEGIN
    -- Plantilla nueva. El generador puede estar atrasado respecto de la tabla (plantillas cargadas
    -- con codigo manual): se avanza hasta un codigo libre para no pisar una plantilla existente.
    COD_PLAN = GEN_ID(GEN_PLANTILLAS_NOTIFICACIONES, 1);
    WHILE (EXISTS(SELECT 1 FROM PLANTILLAS_NOTIFICACIONES P
                  WHERE P.COD_PLANTILLA_NOTIFICACION = :COD_PLAN)) DO
      COD_PLAN = GEN_ID(GEN_PLANTILLAS_NOTIFICACIONES, 1);

    INSERT INTO PLANTILLAS_NOTIFICACIONES (COD_PLANTILLA_NOTIFICACION, EVENTO)
    VALUES (:COD_PLAN, 'CIERREGESTIONSAC');
  END

  -- A partir de aca la fila existe siempre: se completan/actualizan todos sus campos.
  UPDATE OR INSERT INTO PLANTILLAS_NOTIFICACIONES (
    COD_PLANTILLA_NOTIFICACION,
    COD_TIPO_NOTIFICACION,
    COD_METODO_WEBSERVICE,
    NOMBRE,
    EVENTO,
    ACTIVO,
    EDITABLE,
    ASUNTO,
    COPIA,
    CAMPO_DESTINATARIO,
    CAMPO_ADJUNTO,
    COD_REPORTE_WEB,
    COD_INTEGRACION_WEB,
    INTERVALO_CON_EVENT,
    INTERVALO_SIN_EVENT,
    TIPOINTERVALO_CON,
    TIPOINTERVALO_SIN,
    CANT_INTERVALO,
    COD_CORREO,
    ES_CARTA_RECLAMO,
    PLANTILLA
  ) VALUES (
    :COD_PLAN,
    1,                                       -- EMAIL (TIPOS_NOTIFICACIONES.MACRO = 'EMAIL')
    :COD_WS,
    'Email cierre de gestion SAC',
    'CIERREGESTIONSAC',
    1,
    0,
    'Respuesta a tu PQRS-F',
    NULL,
    'EMAIL',
    NULL,
    NULL,
    NULL,
    10,
    600,
    'seg',
    'seg',
    5,                                       -- obligatorio: NULL rompe PROC_GET_EVENTO_NOTIF_PEND
    NULL,
    0,
    '<p>En relaci&oacute;n con la manifestaci&oacute;n presentada con la PQRS-F , despu&eacute;s de nuestra verificaci&oacute;n y an&aacute;lisis compartimos la respuesta.</p>
<p>[RESPUESTA]</p>
<p>Agradecemos que nos hayas compartido tu experiencia, tus opiniones son valiosas para nosotros es importante acompa&ntilde;arte y atender sus manifestaciones.</p>'
  )
  MATCHING (COD_PLANTILLA_NOTIFICACION);

  UPDATE OR INSERT INTO PARAMS_PLANTILLAS_NOTIF (
    COD_PLANTILLA_NOTIFICACION,
    ORDEN,
    NOMBRE,
    TIPO_DATO,
    NOMBRE_PARAM_REPORTE
  ) VALUES (
    :COD_PLAN,
    1,
    'P_COD_MENSAJE_CLIENTE',
    'Entero',
    NULL
  )
  MATCHING (COD_PLANTILLA_NOTIFICACION, ORDEN);
END^

SET TERM ; ^

-- Verificacion: debe devolver 1 fila con COD_METODO_WEBSERVICE no nulo, ACTIVO = 1 y el parametro
-- P_COD_MENSAJE_CLIENTE. Sin filas = faltaba el webservice PROC_GET_DATOS_NOTIF_CIERRE_REC en esta base.
SELECT P.COD_PLANTILLA_NOTIFICACION, P.EVENTO, P.COD_METODO_WEBSERVICE, P.ACTIVO,
       P.CANT_INTERVALO, X.ORDEN, X.NOMBRE, X.TIPO_DATO
FROM PLANTILLAS_NOTIFICACIONES P
LEFT JOIN PARAMS_PLANTILLAS_NOTIF X ON X.COD_PLANTILLA_NOTIFICACION = P.COD_PLANTILLA_NOTIFICACION
WHERE P.EVENTO = 'CIERREGESTIONSAC';
