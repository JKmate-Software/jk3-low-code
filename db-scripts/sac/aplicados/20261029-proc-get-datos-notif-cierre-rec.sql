-- Change: dm-sac-notif-email-cierre-gestion | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-29
-- SP de dataset de la plantilla de notificacion email CIERREGESTIONSAC (cierre de gestion desde la
-- solapa "Actualizar Gestion" de abm/sac). Lo consume el servicio de notificaciones via
-- PLANTILLAS_NOTIFICACIONES.COD_METODO_WEBSERVICE, no un formulario. Objeto nuevo.
-- Inverso: DROP PROCEDURE PROC_GET_DATOS_NOTIF_CIERRE_REC;
--          (antes, borrar el webservice PROC_GET_DATOS_NOTIF_CIERRE_REC y la plantilla que lo usa)

SET TERM ^ ;

/*
  Nombre:               PROC_GET_DATOS_NOTIF_CIERRE_REC
  Descripcion:          Devuelve los datos de reemplazo de marcadores de la plantilla CIERREGESTIONSAC
                        para un mensaje de reclamo (la actualizacion que cerro la gestion): cliente,
                        email, numero de reclamo, fecha dd/mm/aaaa y la respuesta (MENSAJE del
                        mensaje) escapada como HTML, con los saltos de linea como <br>. Sin filas si
                        el mensaje no pertenece a ningun reclamo.
  Ultima modificacion:  2026-10-29 - creacion
*/
CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_CIERRE_REC (
    P_COD_MENSAJE_CLIENTE  INTEGER
)
RETURNS (
    COD_MENSAJE_CLIENTE  INTEGER,
    COD_RECLAMO          INTEGER,
    COD_CLIENTE          INTEGER,
    CLIENTE              VARCHAR(150),
    EMAIL                VARCHAR(100),
    FECHA                VARCHAR(10),
    RESPUESTA            VARCHAR(8000)
)
AS
DECLARE VARIABLE FECHA_HORA  TIMESTAMP;
BEGIN
  SELECT FIRST 1
         M.COD_MENSAJE_CLIENTE,
         D.COD_RECLAMO,
         M.COD_CLIENTE,
         COALESCE(NULLIF(TRIM(C.NOMBRE), ''),
                  TRIM(COALESCE(C.NOMBRE_SOLO, '') || ' ' || COALESCE(C.APELLIDO_SOLO, ''))),
         TRIM(C.EMAIL),
         COALESCE(D.FECHA_ORDEN, M.FECHA_HORA),
         CAST(SUBSTRING(COALESCE(M.MENSAJE, '') FROM 1 FOR 8000) AS VARCHAR(8000))
  FROM MENSAJES_CLIENTES M
  INNER JOIN DET_RECLAMOS_CLIENTES D ON D.COD_MENSAJE_CLIENTE = M.COD_MENSAJE_CLIENTE
  INNER JOIN CLIENTES C              ON C.COD_CLIENTE = M.COD_CLIENTE
  WHERE M.COD_MENSAJE_CLIENTE = :P_COD_MENSAJE_CLIENTE
  INTO :COD_MENSAJE_CLIENTE, :COD_RECLAMO, :COD_CLIENTE, :CLIENTE, :EMAIL, :FECHA_HORA, :RESPUESTA;

  IF (:COD_MENSAJE_CLIENTE IS NULL) THEN
    EXIT;

  -- Texto libre del asistente dentro de un cuerpo HTML: escapar antes de insertar los <br>.
  RESPUESTA = REPLACE(:RESPUESTA, '&', '&amp;');
  RESPUESTA = REPLACE(:RESPUESTA, '<', '&lt;');
  RESPUESTA = REPLACE(:RESPUESTA, '>', '&gt;');
  RESPUESTA = REPLACE(:RESPUESTA, ASCII_CHAR(13), '');
  RESPUESTA = REPLACE(:RESPUESTA, ASCII_CHAR(10), '<br>');

  FECHA = LPAD(EXTRACT(DAY   FROM :FECHA_HORA), 2, '0') || '/' ||
          LPAD(EXTRACT(MONTH FROM :FECHA_HORA), 2, '0') || '/' ||
          EXTRACT(YEAR FROM :FECHA_HORA);

  SUSPEND;
END^

SET TERM ; ^
