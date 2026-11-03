-- Change: dm-plantilla-email-alta-reclamo-autogestion | Script general de despliegue (sin EXECUTE BLOCK)
-- Notificacion email de alta de solicitud desde autogestion (abm/ingreso_reclamo, plantilla ALTARECLAMOAUTG).
-- Armado a partir de los scripts aplicados en DESARROLLO (db-scripts/ingreso_reclamo/aplicados/20261021-*).
--
-- ORDEN DE DESPLIEGUE EN LA BASE DESTINO:
--   0. Respaldar PROC_INSERT_RECLAMO_ARCHIVO de la base destino (objeto EXISTENTE que este script
--      reemplaza). Comparar su version con la de la PARTE 1: si difiere de la de DESARROLLO mas alla de
--      la salida COD_RECLAMO, no correr esa sentencia y revisarlo antes.
--   1. Correr la PARTE 1 (tres SP).
--   2. Crear en el IDE JK3 los webservices PROC_GET_DATOS_NOTIF_RECLAMO y PROC_PROGRAMAR_NOTIF_RECLAMO
--      (desde el procedure) y linkear PROC_PROGRAMAR_NOTIF_RECLAMO al formulario abm/ingreso_reclamo.
--      El webservice PROC_INSERT_RECLAMO_ARCHIVO ya existe y no cambia (SELECT *: la salida nueva sale sola).
--   3. Correr la PARTE 2 (plantilla). Sin el webservice PROC_GET_DATOS_NOTIF_RECLAMO no inserta nada:
--      el SELECT de verificacion del final no devuelve filas.
--   4. Llevar la version nueva del evento CONTROL_FORM_100201508_CLICK de abm/ingreso_reclamo.
--
-- Requisitos en la base destino: PROC_INSERT_MENSAJE_RECLAMO y PROC_IN_ARCHIVO_AD_SAC (los usa
-- PROC_INSERT_RECLAMO_ARCHIVO) y el generador GEN_EVENTOS_NOTIFICACIONES.
-- Se puede reejecutar completo: los SP son CREATE OR ALTER y la plantilla no se duplica (busca por EVENTO).
--
-- Inverso:
--   DELETE FROM PARAMS_PLANTILLAS_NOTIF WHERE COD_PLANTILLA_NOTIFICACION =
--     (SELECT COD_PLANTILLA_NOTIFICACION FROM PLANTILLAS_NOTIFICACIONES WHERE EVENTO = 'ALTARECLAMOAUTG');
--   DELETE FROM PLANTILLAS_NOTIFICACIONES WHERE EVENTO = 'ALTARECLAMOAUTG';
--     (solo si no hay EVENTOS_NOTIFICACIONES encolados con esa plantilla)
--   Borrar los webservices PROC_PROGRAMAR_NOTIF_RECLAMO y PROC_GET_DATOS_NOTIF_RECLAMO.
--   DROP PROCEDURE PROC_PROGRAMAR_NOTIF_RECLAMO;
--   DROP PROCEDURE PROC_GET_DATOS_NOTIF_RECLAMO;
--   PROC_INSERT_RECLAMO_ARCHIVO: volver a aplicar el respaldo del paso 0.

-- =====================================================================================
-- PARTE 1: STORED PROCEDURES
-- =====================================================================================

SET TERM ^ ;

/*
  Nombre:               PROC_GET_DATOS_NOTIF_RECLAMO
  Descripcion:          Datos del reclamo y del cliente para la plantilla de notificacion email
                        ALTARECLAMOAUTG. Toma la categoria del PRIMER mensaje del reclamo (la que
                        eligio el cliente al dar el alta) y su categoria padre directa.
                        Reclamo inexistente: dataset vacio.
  Ultima modificacion:  2026-10-06 - Diego Medina - creacion
*/
CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_RECLAMO (
    P_COD_RECLAMO INTEGER
)
RETURNS (
    COD_RECLAMO      INTEGER,
    COD_CLIENTE      INTEGER,
    CLIENTE          VARCHAR(150),
    EMAIL            VARCHAR(100),
    CATEGORIA        VARCHAR(50),
    CATEGORIA_PADRE  VARCHAR(50),
    TIPO_SOLICITUD   VARCHAR(103),
    FECHA            VARCHAR(10)
)
AS
DECLARE VARIABLE FECHA_ORDEN TIMESTAMP;
BEGIN
  SELECT FIRST 1
         D.COD_RECLAMO,
         M.COD_CLIENTE,
         COALESCE(NULLIF(TRIM(C.NOMBRE), ''),
                  TRIM(COALESCE(C.NOMBRE_SOLO, '') || ' ' || COALESCE(C.APELLIDO_SOLO, ''))),
         TRIM(C.EMAIL),
         CM.CATEGORIA,
         CP.CATEGORIA,
         D.FECHA_ORDEN
  FROM DET_RECLAMOS_CLIENTES D
  INNER JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = D.COD_MENSAJE_CLIENTE
  INNER JOIN CLIENTES C          ON C.COD_CLIENTE = M.COD_CLIENTE
  INNER JOIN CAT_MENSAJE CM      ON CM.COD_CATEGORIA_MENSAJE = M.COD_CATEGORIA_MENSAJE
  LEFT  JOIN CAT_MENSAJE CP      ON CP.COD_CATEGORIA_MENSAJE = CM.COD_CAT_MENSAJE_PADRE
  WHERE D.COD_RECLAMO = :P_COD_RECLAMO
  ORDER BY D.FECHA_ORDEN
  INTO :COD_RECLAMO, :COD_CLIENTE, :CLIENTE, :EMAIL,
       :CATEGORIA, :CATEGORIA_PADRE, :FECHA_ORDEN;

  IF (:COD_RECLAMO IS NULL) THEN
    EXIT;

  TIPO_SOLICITUD = IIF(:CATEGORIA_PADRE IS NULL, :CATEGORIA,
                       :CATEGORIA_PADRE || ' - ' || :CATEGORIA);

  FECHA = LPAD(EXTRACT(DAY   FROM :FECHA_ORDEN), 2, '0') || '/' ||
          LPAD(EXTRACT(MONTH FROM :FECHA_ORDEN), 2, '0') || '/' ||
          EXTRACT(YEAR FROM :FECHA_ORDEN);

  SUSPEND;
END^

/*
  Nombre:               PROC_PROGRAMAR_NOTIF_RECLAMO
  Descripcion:          Encola la notificacion de alta de solicitud de autogestion de un reclamo
                        (EVENTOS_NOTIFICACIONES + PARAMS_EVENTOS_NOTIF). Resuelve la plantilla por
                        EVENTO = 'ALTARECLAMOAUTG'. No encola (RESULTADO = 0 + motivo) si la
                        plantilla no existe o esta inactiva, si el reclamo no existe o no es de
                        P_COD_CLIENTE, si el cliente no tiene email o si el reclamo ya tiene un
                        evento encolado.
  Ultima modificacion:  2026-10-21 - Diego Medina - creacion
*/
CREATE OR ALTER PROCEDURE PROC_PROGRAMAR_NOTIF_RECLAMO (
    P_COD_RECLAMO  INTEGER,
    P_COD_CLIENTE  INTEGER
)
RETURNS (
    RESULTADO      SMALLINT,
    MENSAJE_ERROR  VARCHAR(300)
)
AS
DECLARE VARIABLE COD_PLANTILLA           INTEGER;
DECLARE VARIABLE ACTIVO                  SMALLINT;
DECLARE VARIABLE COD_CLIENTE_RECLAMO     INTEGER;
DECLARE VARIABLE EMAIL                   VARCHAR(100);
DECLARE VARIABLE COD_EVENTO_NOTIFICACION INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION, P.ACTIVO
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'ALTARECLAMOAUTG'
  INTO :COD_PLANTILLA, :ACTIVO;

  IF (:COD_PLANTILLA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la plantilla de notificacion ALTARECLAMOAUTG.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:ACTIVO, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'La plantilla de notificacion ALTARECLAMOAUTG esta inactiva.';
    SUSPEND;
    EXIT;
  END

  -- Cliente y email del primer mensaje del reclamo (el del alta), igual que PROC_GET_DATOS_NOTIF_RECLAMO.
  SELECT FIRST 1 M.COD_CLIENTE, TRIM(C.EMAIL)
  FROM DET_RECLAMOS_CLIENTES D
  INNER JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = D.COD_MENSAJE_CLIENTE
  INNER JOIN CLIENTES C          ON C.COD_CLIENTE = M.COD_CLIENTE
  WHERE D.COD_RECLAMO = :P_COD_RECLAMO
  ORDER BY D.FECHA_ORDEN
  INTO :COD_CLIENTE_RECLAMO, :EMAIL;

  IF (:COD_CLIENTE_RECLAMO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El reclamo ' || COALESCE(CAST(:P_COD_RECLAMO AS VARCHAR(12)), 'NULL') || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_CLIENTE IS NULL OR :COD_CLIENTE_RECLAMO <> :P_COD_CLIENTE) THEN
  BEGIN
    MENSAJE_ERROR = 'El reclamo ' || :P_COD_RECLAMO || ' no pertenece al cliente indicado.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:EMAIL, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'El cliente del reclamo ' || :P_COD_RECLAMO || ' no tiene email cargado.';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS(SELECT 1
             FROM PARAMS_EVENTOS_NOTIF X
             WHERE X.COD_PLANTILLA_NOTIFICACION = :COD_PLANTILLA
               AND X.NOMBRE = 'P_COD_RECLAMO'
               AND X.VALOR_ENTERO = :P_COD_RECLAMO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El reclamo ' || :P_COD_RECLAMO || ' ya tiene la notificacion de alta encolada.';
    SUSPEND;
    EXIT;
  END

  COD_EVENTO_NOTIFICACION = GEN_ID(GEN_EVENTOS_NOTIFICACIONES, 1);

  INSERT INTO EVENTOS_NOTIFICACIONES (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, FECHA_HORA_CARGA, FECHA_HORA_PROGRAMACION
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
  );

  INSERT INTO PARAMS_EVENTOS_NOTIF (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, ORDEN, VALOR_ENTERO, NOMBRE
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, 1, :P_COD_RECLAMO, 'P_COD_RECLAMO'
  );

  RESULTADO = 1;
  SUSPEND;
END^

-- OBJETO EXISTENTE: respaldar antes (paso 0). Cambio aditivo: agrega la salida COD_RECLAMO
-- (tomada de COD_RECLAMO_RES de PROC_INSERT_MENSAJE_RECLAMO); entrada y salidas previas sin cambios.
CREATE OR ALTER PROCEDURE PROC_INSERT_RECLAMO_ARCHIVO (
    COD_CLIENTE INTEGER,
    COD_CATEGORIA_MENSAJE INTEGER,
    COD_USUARIO INTEGER,
    COD_RESULTADO_RECLAMO INTEGER,
    MENSAJE BLOB SUB_TYPE TEXT,
    FECHA_HORA_AGENDA TIMESTAMP,
    RUTA_ENTRA VARCHAR(200),
    RUTA_REAL_ENTRA VARCHAR(200),
    OBSERVACIONES_ENTRA VARCHAR(500)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(400),
    COD_RECLAMO INTEGER
)
AS
DECLARE VARIABLE COD_MENSAJE_CLIENTE INTEGER;
DECLARE VARIABLE COD_VENDEDOR INTEGER;
DECLARE VARIABLE COD_ENTIDAD INTEGER;
DECLARE VARIABLE COD_EVENTO INTEGER;
DECLARE VARIABLE COD_ORIGEN_MENSAJE INTEGER;
DECLARE VARIABLE COD_USUARIO_DESTINO INTEGER;
DECLARE VARIABLE COD_AREA_USUARIO INTEGER;
DECLARE VARIABLE COD_SUCURSAL INTEGER;
DECLARE VARIABLE COD_PROPUESTA INTEGER;
DECLARE VARIABLE COSTO_RECLAMO NUMERIC(12, 3);
DECLARE VARIABLE MOTIVO_ANULACION BLOB SUB_TYPE 1 SEGMENT SIZE 80;
DECLARE VARIABLE COD_SERVICIO_SEPELIO INTEGER;
DECLARE VARIABLE SEMAFORO VARCHAR(50);
BEGIN
  COD_VENDEDOR = NULL;
  COD_ENTIDAD = NULL;
  COD_RECLAMO = NULL;
  COD_EVENTO = NULL;
  COD_ORIGEN_MENSAJE = NULL;
  COD_USUARIO_DESTINO = NULL;
  COD_AREA_USUARIO = NULL;
  COD_SUCURSAL = NULL;
  COD_PROPUESTA = NULL;
  COSTO_RECLAMO = NULL;
  MOTIVO_ANULACION = NULL;
  COD_SERVICIO_SEPELIO = NULL;
  SEMAFORO = NULL;

  SELECT P.RESULTADO, P.COD_MENSAJE_CLIENTE, P.COD_RECLAMO_RES FROM PROC_INSERT_MENSAJE_RECLAMO(
    :COD_CLIENTE, :COD_CATEGORIA_MENSAJE, :COD_USUARIO, :MENSAJE,
    :COD_VENDEDOR, :COD_ENTIDAD, :COD_RESULTADO_RECLAMO, :COD_RECLAMO,
    :COD_EVENTO, :COD_ORIGEN_MENSAJE, :COD_USUARIO_DESTINO, :COD_AREA_USUARIO,
    :COD_SUCURSAL, :COD_PROPUESTA, :COSTO_RECLAMO, :MOTIVO_ANULACION,
    :FECHA_HORA_AGENDA, :COD_SERVICIO_SEPELIO, :SEMAFORO) P
  INTO :RESULTADO, :COD_MENSAJE_CLIENTE, :COD_RECLAMO;

  EXECUTE PROCEDURE PROC_IN_ARCHIVO_AD_SAC(:RUTA_ENTRA, :RUTA_REAL_ENTRA, :OBSERVACIONES_ENTRA, :COD_MENSAJE_CLIENTE)
  RETURNING_VALUES :RESULTADO, :MENSAJE_ERROR;

  SUSPEND;
END^

SET TERM ; ^

COMMIT;

-- =====================================================================================
-- PARTE 2: PLANTILLA ALTARECLAMOAUTG (correr despues de crear los webservices)
-- =====================================================================================

-- 2.1 Alta de la fila, solo si existe el webservice de datos y la plantilla todavia no existe.
--     El codigo es el mayor entre el generador y MAX + 1: el generador puede estar atrasado
--     respecto de plantillas cargadas con codigo manual.
INSERT INTO PLANTILLAS_NOTIFICACIONES (COD_PLANTILLA_NOTIFICACION, EVENTO)
SELECT MAXVALUE(GEN_ID(GEN_PLANTILLAS_NOTIFICACIONES, 1),
                (SELECT COALESCE(MAX(X.COD_PLANTILLA_NOTIFICACION), 0) + 1
                 FROM PLANTILLAS_NOTIFICACIONES X)),
       'ALTARECLAMOAUTG'
FROM RDB$DATABASE
WHERE EXISTS (SELECT 1 FROM METODOS_WEBSERVICES W
              WHERE W.NOMBRE = 'PROC_GET_DATOS_NOTIF_RECLAMO')
  AND NOT EXISTS (SELECT 1 FROM PLANTILLAS_NOTIFICACIONES P
                  WHERE P.EVENTO = 'ALTARECLAMOAUTG');

-- 2.2 Datos de la plantilla (sirve tambien para corregir el texto en una base donde ya existe).
UPDATE PLANTILLAS_NOTIFICACIONES
SET COD_TIPO_NOTIFICACION    = 1,              -- EMAIL (TIPOS_NOTIFICACIONES.MACRO = 'EMAIL')
    COD_METODO_WEBSERVICE    = (SELECT FIRST 1 W.COD_METODO_WEBSERVICE
                                FROM METODOS_WEBSERVICES W
                                WHERE W.NOMBRE = 'PROC_GET_DATOS_NOTIF_RECLAMO'),
    NOMBRE                   = 'Email alta de solicitud autogestion',
    ACTIVO                   = 1,
    EDITABLE                 = 0,
    ASUNTO                   = 'Recibimos tu solicitud N° [COD_RECLAMO] - [TIPO_SOLICITUD]',
    COPIA                    = NULL,
    CAMPO_DESTINATARIO       = 'EMAIL',
    CAMPO_ADJUNTO            = NULL,
    COD_REPORTE_WEB          = NULL,
    COD_INTEGRACION_WEB      = NULL,
    INTERVALO_CON_EVENT      = 10,
    INTERVALO_SIN_EVENT      = 600,
    TIPOINTERVALO_CON        = 'seg',
    TIPOINTERVALO_SIN        = 'seg',
    CANT_INTERVALO           = 5,              -- obligatorio: NULL rompe PROC_GET_EVENTO_NOTIF_PEND
    COD_CORREO               = NULL,
    ES_CARTA_RECLAMO         = 0,
    PLANTILLA                = '<p><strong>Inicio de solicitud</strong></p>
<p>Hola [CLIENTE]:</p>
<p>Te confirmamos que el [FECHA] registramos tu solicitud de <strong>[TIPO_SOLICITUD]</strong> con el n&uacute;mero <strong>[COD_RECLAMO]</strong>.</p>
<p>Nuestro equipo revisar&aacute; tu caso y adelantar&aacute; las gestiones necesarias para brindarte una respuesta oportuna.</p>
<p>Tus manifestaciones son importantes para fortalecer nuestros procesos, mejorar continuamente la calidad de nuestros servicios y brindarte una atenci&oacute;n m&aacute;s cercana y oportuna.</p>
<p><small>Este es un mensaje autom&aacute;tico, por favor no lo respondas.</small></p>'
WHERE EVENTO = 'ALTARECLAMOAUTG';

-- 2.3 Parametro de la plantilla, solo si todavia no esta cargado.
INSERT INTO PARAMS_PLANTILLAS_NOTIF (
  COD_PLANTILLA_NOTIFICACION, ORDEN, NOMBRE, TIPO_DATO, NOMBRE_PARAM_REPORTE
)
SELECT P.COD_PLANTILLA_NOTIFICACION, 1, 'P_COD_RECLAMO', 'Entero', NULL
FROM PLANTILLAS_NOTIFICACIONES P
WHERE P.EVENTO = 'ALTARECLAMOAUTG'
  AND NOT EXISTS (SELECT 1 FROM PARAMS_PLANTILLAS_NOTIF X
                  WHERE X.COD_PLANTILLA_NOTIFICACION = P.COD_PLANTILLA_NOTIFICACION
                    AND X.ORDEN = 1);

COMMIT;

-- Verificacion: 1 fila con COD_METODO_WEBSERVICE no nulo, ACTIVO = 1 y el parametro P_COD_RECLAMO.
-- Sin filas = faltaba el webservice PROC_GET_DATOS_NOTIF_RECLAMO en esta base.
SELECT P.COD_PLANTILLA_NOTIFICACION, P.EVENTO, P.COD_METODO_WEBSERVICE, P.ACTIVO,
       P.CANT_INTERVALO, X.ORDEN, X.NOMBRE, X.TIPO_DATO
FROM PLANTILLAS_NOTIFICACIONES P
LEFT JOIN PARAMS_PLANTILLAS_NOTIF X ON X.COD_PLANTILLA_NOTIFICACION = P.COD_PLANTILLA_NOTIFICACION
WHERE P.EVENTO = 'ALTARECLAMOAUTG';
