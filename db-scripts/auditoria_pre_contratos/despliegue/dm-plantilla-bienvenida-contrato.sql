-- Pedido directo (sin change) | Script general de despliegue (sin EXECUTE BLOCK)
-- Carta de bienvenida por email al autorizar un contrato (abm/autorizar_contrato_credito, precompilador
-- PRJ_IVAN_MARTINEZ, plantilla BIENVENIDACONTRATO). Reemplaza el envio directo desde el navegador de
-- enviarCorreoIvanMartinez por un evento del servicio de notificaciones, con el contrato adjunto.
-- Armado a partir de db-scripts/auditoria_pre_contratos/aplicados/20261102-*, 20261103-* y
-- pendientes/02-plantilla-notif-bienvenida-contrato.sql.
--
-- ORDEN DE DESPLIEGUE EN LA BASE DESTINO:
--   1. Correr la PARTE 1 (dos SP, objetos nuevos).
--   2. Crear en el IDE JK3 los webservices desde el procedure:
--        - PROC_GET_DATOS_NOTIF_BIENV_CTR  (parametro @P_COD_CONTRATO; lo usa la plantilla, no hace
--          falta linkearlo a ningun formulario)
--        - PROC_PROGRAMAR_NOTIF_BIENV_CTR  (parametro @P_COD_CONTRATO; linkearlo a
--          abm/autorizar_contrato_credito)
--   3. Correr la PARTE 2 (plantilla). Sin el webservice PROC_GET_DATOS_NOTIF_BIENV_CTR o el reporte
--      reporteContratoPrestacionServFunNecFut no inserta nada: el SELECT de verificacion del final no
--      devuelve filas.
--   4. Llevar la version nueva del evento BTN_AUTORIZAR_CLICK (control 11116374) de
--      abm/autorizar_contrato_credito. Llevarlo DESPUES del paso 3: sin plantilla, al autorizar se
--      muestra "No existe la plantilla de notificacion BIENVENIDACONTRATO" y no sale ningun mail.
--
-- Requisitos en la base destino: reporte web reporteContratoPrestacionServFunNecFut (webservice
-- wsListarDatosPreContratos con parametro COD_PRE_CONTRATO), PROC_GET_FORMATO_CONTRATO, generadores
-- GEN_PLANTILLAS_NOTIFICACIONES y GEN_EVENTOS_NOTIFICACIONES, y el servicio de notificaciones
-- procesando el evento BIENVENIDACONTRATO.
-- Se puede reejecutar completo: los SP son CREATE OR ALTER y la plantilla no se duplica (busca por EVENTO).
--
-- Adjunto: siempre el COD_REPORTE_WEB de la plantilla (reporteContratoPrestacionServFunNecFut).
-- PROC_PROGRAMAR_NOTIF_BIENV_CTR graba en el evento el reporte que resuelve PROC_GET_FORMATO_CONTRATO,
-- pero PROC_GET_EVENTO_NOTIF_PEND hoy solo lee el de la plantilla (pendiente para otro change).
--
-- Inverso:
--   DELETE FROM PARAMS_PLANTILLAS_NOTIF WHERE COD_PLANTILLA_NOTIFICACION =
--     (SELECT COD_PLANTILLA_NOTIFICACION FROM PLANTILLAS_NOTIFICACIONES WHERE EVENTO = 'BIENVENIDACONTRATO');
--   DELETE FROM PLANTILLAS_NOTIFICACIONES WHERE EVENTO = 'BIENVENIDACONTRATO';
--     (solo si no hay EVENTOS_NOTIFICACIONES encolados con esa plantilla)
--   Volver a la version anterior del evento BTN_AUTORIZAR_CLICK (envio directo).
--   Borrar los webservices PROC_PROGRAMAR_NOTIF_BIENV_CTR y PROC_GET_DATOS_NOTIF_BIENV_CTR.
--   DROP PROCEDURE PROC_PROGRAMAR_NOTIF_BIENV_CTR;
--   DROP PROCEDURE PROC_GET_DATOS_NOTIF_BIENV_CTR;

-- =====================================================================================
-- PARTE 1: STORED PROCEDURES
-- =====================================================================================

SET TERM ^ ;

/*
  Nombre:               PROC_GET_DATOS_NOTIF_BIENV_CTR
  Descripcion:          Devuelve los datos de reemplazo de marcadores de la plantilla
                        BIENVENIDACONTRATO para un contrato de PRE_CONTRATOS: cliente (nombre para
                        el saludo y el asunto), email destinatario y numero de contrato. Sin filas si
                        el contrato no existe.
  Ultima modificacion:  2026-11-02 - creacion
*/
CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_BIENV_CTR (
    P_COD_CONTRATO  INTEGER
)
RETURNS (
    COD_CONTRATO  INTEGER,
    COD_CLIENTE   INTEGER,
    CLIENTE       VARCHAR(150),
    EMAIL         VARCHAR(100)
)
AS
BEGIN
  SELECT FIRST 1
         P.COD_CONTRATO,
         P.COD_CLIENTE,
         COALESCE(NULLIF(TRIM(COALESCE(C.NOMBRE_SOLO, '') || ' ' || COALESCE(C.APELLIDO_SOLO, '')), ''),
                  TRIM(C.NOMBRE)),
         TRIM(C.EMAIL)
  FROM PRE_CONTRATOS P
  INNER JOIN CLIENTES C ON C.COD_CLIENTE = P.COD_CLIENTE
  WHERE P.COD_CONTRATO = :P_COD_CONTRATO
  INTO :COD_CONTRATO, :COD_CLIENTE, :CLIENTE, :EMAIL;

  IF (:COD_CONTRATO IS NULL) THEN
    EXIT;

  SUSPEND;
END^

/*
  Nombre:               PROC_PROGRAMAR_NOTIF_BIENV_CTR
  Descripcion:          Encola la carta de bienvenida de un contrato (EVENTOS_NOTIFICACIONES +
                        PARAMS_EVENTOS_NOTIF). Resuelve la plantilla por EVENTO = 'BIENVENIDACONTRATO'.
                        No encola (RESULTADO = 0 + motivo) si la plantilla no existe o esta inactiva,
                        si el contrato no existe o esta anulado, si el cliente no tiene email o si el
                        contrato ya tiene la carta encolada.
                        El reporte adjunto es el que PROC_GET_FORMATO_CONTRATO resuelve para el
                        contrato. La plantilla le pasa al reporte solo COD_PRE_CONTRATO: si el
                        reporte resuelto no existe o no recibe ese parametro, el evento queda sin
                        reporte propio (usa el de la plantilla) y MENSAJE_ERROR lo avisa con
                        RESULTADO = 1.
                        Lo llama abm/autorizar_contrato_credito (enviarCorreoIvanMartinez de
                        BTN_AUTORIZAR_CLICK) con P_COD_CONTRATO = COD_PRE_CONTRATO de la grilla.
  Ultima modificacion:  2026-11-02 - creacion
*/
CREATE OR ALTER PROCEDURE PROC_PROGRAMAR_NOTIF_BIENV_CTR (
    P_COD_CONTRATO  INTEGER
)
RETURNS (
    RESULTADO      SMALLINT,
    MENSAJE_ERROR  VARCHAR(500)
)
AS
DECLARE VARIABLE COD_PLANTILLA           INTEGER;
DECLARE VARIABLE ACTIVO                  SMALLINT;
DECLARE VARIABLE COD_CONTRATO            INTEGER;
DECLARE VARIABLE ANULADO                 SMALLINT;
DECLARE VARIABLE EMAIL                   VARCHAR(100);
DECLARE VARIABLE COD_EVENTO_NOTIFICACION INTEGER;
DECLARE VARIABLE REPORTE_JK3             VARCHAR(100);
DECLARE VARIABLE COD_REPORTE_WEB         INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION, P.ACTIVO
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'BIENVENIDACONTRATO'
  INTO :COD_PLANTILLA, :ACTIVO;

  IF (:COD_PLANTILLA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la plantilla de notificacion BIENVENIDACONTRATO.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:ACTIVO, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'La plantilla de notificacion BIENVENIDACONTRATO esta inactiva.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 P.COD_CONTRATO, P.ANULADO, TRIM(C.EMAIL)
  FROM PRE_CONTRATOS P
  INNER JOIN CLIENTES C ON C.COD_CLIENTE = P.COD_CLIENTE
  WHERE P.COD_CONTRATO = :P_COD_CONTRATO
  INTO :COD_CONTRATO, :ANULADO, :EMAIL;

  IF (:COD_CONTRATO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el contrato ' || COALESCE(CAST(:P_COD_CONTRATO AS VARCHAR(12)), 'NULL') || '.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:ANULADO, 0) = 1) THEN
  BEGIN
    MENSAJE_ERROR = 'El contrato ' || :COD_CONTRATO || ' esta anulado: no se envia la carta de bienvenida.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:EMAIL, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'El cliente del contrato ' || :COD_CONTRATO || ' no tiene email cargado.';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS(SELECT 1
             FROM PARAMS_EVENTOS_NOTIF X
             WHERE X.COD_PLANTILLA_NOTIFICACION = :COD_PLANTILLA
               AND X.NOMBRE = 'P_COD_CONTRATO'
               AND X.VALOR_ENTERO = :P_COD_CONTRATO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El contrato ' || :P_COD_CONTRATO || ' ya tiene la carta de bienvenida encolada.';
    SUSPEND;
    EXIT;
  END

  -- Mismo reporte que imprime la ficha del contrato.
  SELECT FIRST 1 F.REPORTE_JK3
  FROM PROC_GET_FORMATO_CONTRATO(:P_COD_CONTRATO, NULL) F
  WHERE F.RESULTADO = 1
  INTO :REPORTE_JK3;

  -- Solo se usa si existe y recibe COD_PRE_CONTRATO (el unico parametro que la plantilla le pasa).
  SELECT FIRST 1 R.COD_REPORTE_WEB
  FROM REPORTES_WEB R
  WHERE R.NOMBRE = :REPORTE_JK3
    AND EXISTS(SELECT 1
               FROM REPORTES_WEB_WEBSERVICES W
               INNER JOIN PARAMS_METODOS_WEBSERV X ON X.COD_METODO_WEBSERVICE = W.COD_METODO_WEBSERVICE
               WHERE W.COD_REPORTE_WEB = R.COD_REPORTE_WEB
                 AND UPPER(TRIM(X.NOMBRE)) = 'COD_PRE_CONTRATO')
  INTO :COD_REPORTE_WEB;

  IF (:COD_REPORTE_WEB IS NULL) THEN
    MENSAJE_ERROR = 'El reporte del contrato (' || COALESCE(:REPORTE_JK3, 'sin resolver') ||
                    ') no existe o no recibe COD_PRE_CONTRATO: se adjunta el reporte de la plantilla.';

  COD_EVENTO_NOTIFICACION = GEN_ID(GEN_EVENTOS_NOTIFICACIONES, 1);

  INSERT INTO EVENTOS_NOTIFICACIONES (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, FECHA_HORA_CARGA, FECHA_HORA_PROGRAMACION,
    COD_REPORTE_WEB
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
    :COD_REPORTE_WEB                         -- NULL = usa PLANTILLAS_NOTIFICACIONES.COD_REPORTE_WEB
  );

  INSERT INTO PARAMS_EVENTOS_NOTIF (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, ORDEN, VALOR_ENTERO, NOMBRE
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, 1, :P_COD_CONTRATO, 'P_COD_CONTRATO'
  );

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^

COMMIT;

-- =====================================================================================
-- PARTE 2: PLANTILLA BIENVENIDACONTRATO (correr despues de crear los webservices)
-- =====================================================================================

-- 2.1 Alta de la fila, solo si existen el webservice de datos y el reporte, y la plantilla todavia no
--     existe. El codigo es el mayor entre el generador y MAX + 1: el generador puede estar atrasado
--     respecto de plantillas cargadas con codigo manual.
INSERT INTO PLANTILLAS_NOTIFICACIONES (COD_PLANTILLA_NOTIFICACION, EVENTO)
SELECT MAXVALUE(GEN_ID(GEN_PLANTILLAS_NOTIFICACIONES, 1),
                (SELECT COALESCE(MAX(X.COD_PLANTILLA_NOTIFICACION), 0) + 1
                 FROM PLANTILLAS_NOTIFICACIONES X)),
       'BIENVENIDACONTRATO'
FROM RDB$DATABASE
WHERE EXISTS (SELECT 1 FROM METODOS_WEBSERVICES W
              WHERE W.NOMBRE = 'PROC_GET_DATOS_NOTIF_BIENV_CTR')
  AND EXISTS (SELECT 1 FROM REPORTES_WEB R
              WHERE R.NOMBRE = 'reporteContratoPrestacionServFunNecFut')
  AND NOT EXISTS (SELECT 1 FROM PLANTILLAS_NOTIFICACIONES P
                  WHERE P.EVENTO = 'BIENVENIDACONTRATO');

-- 2.2 Datos de la plantilla (sirve tambien para corregir el texto en una base donde ya existe).
UPDATE PLANTILLAS_NOTIFICACIONES
SET COD_TIPO_NOTIFICACION    = 1,              -- EMAIL (TIPOS_NOTIFICACIONES.MACRO = 'EMAIL')
    COD_METODO_WEBSERVICE    = (SELECT FIRST 1 W.COD_METODO_WEBSERVICE
                                FROM METODOS_WEBSERVICES W
                                WHERE W.NOMBRE = 'PROC_GET_DATOS_NOTIF_BIENV_CTR'),
    NOMBRE                   = 'Email carta de bienvenida contrato',
    ACTIVO                   = 1,
    EDITABLE                 = 0,
    ASUNTO                   = 'Contrato Protecci&oacute;n Familiar [CLIENTE]',
    COPIA                    = 'cobranzas@proteccionfamiliar.cl',   -- copia oculta
    CAMPO_DESTINATARIO       = 'EMAIL',
    CAMPO_ADJUNTO            = NULL,           -- el adjunto es el reporte web
    COD_REPORTE_WEB          = (SELECT FIRST 1 R.COD_REPORTE_WEB
                                FROM REPORTES_WEB R
                                WHERE R.NOMBRE = 'reporteContratoPrestacionServFunNecFut'),
    COD_INTEGRACION_WEB      = NULL,
    INTERVALO_CON_EVENT      = 10,
    INTERVALO_SIN_EVENT      = 600,
    TIPOINTERVALO_CON        = 'seg',
    TIPOINTERVALO_SIN        = 'seg',
    CANT_INTERVALO           = 5,              -- obligatorio: NULL rompe PROC_GET_EVENTO_NOTIF_PEND
    COD_CORREO               = NULL,
    ES_CARTA_RECLAMO         = 0,
    PLANTILLA                = '<p>Carta de Bienvenida</p>
<br>
<p>Estimado(a) [CLIENTE]</p>
<br>
<p>Es un placer para nosotros darle la bienvenida a PROTECCI&Oacute;N FAMILIAR, nos alegra que haya confiado en nosotros para proteger lo que m&aacute;s valora, su familia.</p>
<br>
<p>Su reciente contrataci&oacute;n es un paso importante hacia la tranquilidad y seguridad que todos deseamos. En nombre de PROTECCI&Oacute;N FAMILIAR nos comprometemos a hacerlo sentir seguro y acompa&ntilde;ado en momentos dif&iacute;ciles, dej&aacute;ndole la tranquilidad que estaremos para usted en todo momento.</p>
<br>
<p>Nuestro equipo de atenci&oacute;n al cliente est&aacute; disponible para resolver cualquier consulta o duda que pueda surgir en cualquier momento. El compromiso es ofrecerle el apoyo necesario para que su experiencia con nosotros sea lo m&aacute;s fluida posible. No dude en contactarnos a trav&eacute;s de nuestro correo electr&oacute;nico <a href="mailto:cobranzas@proteccionfamiliar.cl">cobranzas@proteccionfamiliar.cl</a> para cualquier pregunta o asistencia que requiera.</p>
<br>
<p>Adjunto a esta carta encontrar&aacute;:</p>
<ul>
    <li>Contrato con los T&eacute;rminos y condiciones.</li>
    <li>Gu&iacute;a de beneficios.</li>
    <li>Plan de pago convenido.</li>
</ul>
<br>
<p>Agradecemos sinceramente la confianza depositada en nosotros y esperamos construir una relaci&oacute;n que le aporte seguridad y tranquilidad en momentos dif&iacute;ciles.</p>
<br>
<p>Atentamente,</p>'
WHERE EVENTO = 'BIENVENIDACONTRATO';

-- 2.3 Parametro de la plantilla: va al webservice de datos como @P_COD_CONTRATO y al reporte como
--     COD_PRE_CONTRATO. Solo si todavia no esta cargado.
INSERT INTO PARAMS_PLANTILLAS_NOTIF (
  COD_PLANTILLA_NOTIFICACION, ORDEN, NOMBRE, TIPO_DATO, NOMBRE_PARAM_REPORTE
)
SELECT P.COD_PLANTILLA_NOTIFICACION, 1, 'P_COD_CONTRATO', 'Entero', 'COD_PRE_CONTRATO'
FROM PLANTILLAS_NOTIFICACIONES P
WHERE P.EVENTO = 'BIENVENIDACONTRATO'
  AND NOT EXISTS (SELECT 1 FROM PARAMS_PLANTILLAS_NOTIF X
                  WHERE X.COD_PLANTILLA_NOTIFICACION = P.COD_PLANTILLA_NOTIFICACION
                    AND X.ORDEN = 1);

COMMIT;

-- Verificacion: 1 fila con COD_METODO_WEBSERVICE y COD_REPORTE_WEB no nulos, ACTIVO = 1, COPIA
-- cargada y el parametro P_COD_CONTRATO -> COD_PRE_CONTRATO. Sin filas = faltaba el webservice
-- PROC_GET_DATOS_NOTIF_BIENV_CTR o el reporte reporteContratoPrestacionServFunNecFut en esta base.
SELECT P.COD_PLANTILLA_NOTIFICACION, P.EVENTO, P.COD_METODO_WEBSERVICE, P.COD_REPORTE_WEB, P.ACTIVO,
       P.COPIA, P.CANT_INTERVALO, X.ORDEN, X.NOMBRE, X.TIPO_DATO, X.NOMBRE_PARAM_REPORTE
FROM PLANTILLAS_NOTIFICACIONES P
LEFT JOIN PARAMS_PLANTILLAS_NOTIF X ON X.COD_PLANTILLA_NOTIFICACION = P.COD_PLANTILLA_NOTIFICACION
WHERE P.EVENTO = 'BIENVENIDACONTRATO';
