-- Change: dm-plantilla-email-alta-reclamo-autogestion | Task: 3.2 | Server: manual | Aplicado: 2026-10-21
-- Change: dm-plantilla-email-alta-reclamo-autogestion
-- Configuracion POR BASE de la plantilla de notificacion email ALTARECLAMOAUTG (alta de solicitud
-- desde autogestion, abm/ingreso_reclamo).
--
-- Requisitos previos en la base destino:
--   1. SP PROC_GET_DATOS_NOTIF_RECLAMO aplicado.
--   2. Webservice PROC_GET_DATOS_NOTIF_RECLAMO creado.
-- Si falta el webservice, el bloque termina sin insertar nada (ver SELECT de verificacion al final).
--
-- Idempotente por EVENTO: si la plantilla ya existe, actualiza sus campos sobre el mismo
-- COD_PLANTILLA_NOTIFICACION (sirve tambien para corregir el texto). Sin codigos fijos.

SET TERM ^ ;

EXECUTE BLOCK
AS
  DECLARE VARIABLE COD_WS   INTEGER;
  DECLARE VARIABLE COD_PLAN INTEGER;
BEGIN
  SELECT FIRST 1 W.COD_METODO_WEBSERVICE
  FROM METODOS_WEBSERVICES W
  WHERE W.NOMBRE = 'PROC_GET_DATOS_NOTIF_RECLAMO'
  INTO :COD_WS;

  IF (:COD_WS IS NULL) THEN
    EXIT;

  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'ALTARECLAMOAUTG'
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
    VALUES (:COD_PLAN, 'ALTARECLAMOAUTG');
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
    'Email alta de solicitud autogestion',
    'ALTARECLAMOAUTG',
    1,
    0,
    'Recibimos tu solicitud N° [COD_RECLAMO] - [TIPO_SOLICITUD]',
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
    '<p><strong>Inicio de solicitud</strong></p>
<p>Hola [CLIENTE]:</p>
<p>Te confirmamos que el [FECHA] registramos tu solicitud de <strong>[TIPO_SOLICITUD]</strong> con el n&uacute;mero <strong>[COD_RECLAMO]</strong>.</p>
<p>Nuestro equipo revisar&aacute; tu caso y adelantar&aacute; las gestiones necesarias para brindarte una respuesta oportuna.</p>
<p>Tus manifestaciones son importantes para fortalecer nuestros procesos, mejorar continuamente la calidad de nuestros servicios y brindarte una atenci&oacute;n m&aacute;s cercana y oportuna.</p>
<p><small>Este es un mensaje autom&aacute;tico, por favor no lo respondas.</small></p>'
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
    'P_COD_RECLAMO',
    'Entero',
    NULL
  )
  MATCHING (COD_PLANTILLA_NOTIFICACION, ORDEN);
END^

SET TERM ; ^

-- Verificacion: debe devolver 1 fila con COD_METODO_WEBSERVICE no nulo, ACTIVO = 1 y el parametro
-- P_COD_RECLAMO. Sin filas = faltaba el webservice PROC_GET_DATOS_NOTIF_RECLAMO en esta base.
SELECT P.COD_PLANTILLA_NOTIFICACION, P.EVENTO, P.COD_METODO_WEBSERVICE, P.ACTIVO,
       P.CANT_INTERVALO, X.ORDEN, X.NOMBRE, X.TIPO_DATO
FROM PLANTILLAS_NOTIFICACIONES P
LEFT JOIN PARAMS_PLANTILLAS_NOTIF X ON X.COD_PLANTILLA_NOTIFICACION = P.COD_PLANTILLA_NOTIFICACION
WHERE P.EVENTO = 'ALTARECLAMOAUTG';
