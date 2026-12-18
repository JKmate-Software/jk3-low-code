-- Change: dm-ticket-75773-sac-adjuntos-email-cierre | VERSION CAMPOS DE PAZ (Medellin) - NO aplicar en DESARROLLO
-- Igual a aplicados/20261217-alterar-proc-get-datos-notif-cierre-rec-adjunto.sql, mas la salida EMAILCOPIA
-- que el SP ya tiene en la base del cliente (copia a controlinterno, CAMPO_DESTINATARIO_COPIA = 'EMAILCOPIA').
-- Lo corre el desarrollador a mano en la base de produccion de Campos de Paz.
-- Antes de correrlo, respaldar el SP actual de esa base (extract del CREATE OR ALTER vigente).

SET TERM ^ ;

/*
  Nombre:               PROC_GET_DATOS_NOTIF_CIERRE_REC
  Descripcion:          Devuelve los datos de reemplazo de marcadores de la plantilla CIERREGESTIONSAC
                        para un mensaje de reclamo (la actualizacion que cerro la gestion): cliente,
                        email, numero de reclamo, fecha dd/mm/aaaa y la respuesta (MENSAJE del
                        mensaje) escapada como HTML, con los saltos de linea como <br>. Con
                        P_COD_ARCHIVO de un adjunto de ese mensaje devuelve su RUTA_REAL en
                        RUTA_ADJUNTO y el nombre del archivo en NOMBRE_ARCHIVO; si no (0, nulo o
                        adjunto de otro mensaje), ambos nulos. Sin filas si el mensaje no pertenece
                        a ningun reclamo.
  Ultima modificacion:  2026-12-17 - P_COD_ARCHIVO, RUTA_ADJUNTO y NOMBRE_ARCHIVO (adjunto del email).
                        Version Campos de Paz: conserva la salida EMAILCOPIA.
*/
CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_CIERRE_REC (
    P_COD_MENSAJE_CLIENTE  INTEGER,
    P_COD_ARCHIVO          INTEGER
)
RETURNS (
    COD_MENSAJE_CLIENTE  INTEGER,
    COD_RECLAMO          INTEGER,
    COD_CLIENTE          INTEGER,
    CLIENTE              VARCHAR(150),
    EMAIL                VARCHAR(100),
    EMAILCOPIA           VARCHAR(100),
    FECHA                VARCHAR(10),
    RESPUESTA            VARCHAR(8000),
    RUTA_ADJUNTO         VARCHAR(500),
    NOMBRE_ARCHIVO       VARCHAR(500)
)
AS
DECLARE VARIABLE FECHA_HORA     TIMESTAMP;
DECLARE VARIABLE RUTA_INVERTIDA VARCHAR(500);
DECLARE VARIABLE POS_SEPARADOR  INTEGER;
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

  -- Personalizacion de Campos de Paz (ya existente en su base): copia a control interno
  -- (plantilla CAMPO_DESTINATARIO_COPIA = 'EMAILCOPIA').
  EMAILCOPIA = 'controlinterno@camposdepaz.com.co';

  -- Adjunto del email: solo si pertenece a este mensaje y tiene ruta.
  RUTA_ADJUNTO = NULL;
  NOMBRE_ARCHIVO = NULL;
  IF (COALESCE(:P_COD_ARCHIVO, 0) > 0) THEN
  BEGIN
    SELECT FIRST 1 NULLIF(TRIM(A.RUTA_REAL), '')
    FROM ARCHIVOS_ADJUNTOS_SAC A
    WHERE A.COD_ARCHIVO = :P_COD_ARCHIVO
      AND A.COD_MENSAJE_CLIENTE = :P_COD_MENSAJE_CLIENTE
    INTO :RUTA_ADJUNTO;

    IF (:RUTA_ADJUNTO IS NOT NULL) THEN
    BEGIN
      -- Nombre = lo que sigue al ultimo separador de carpeta ('/' o '\').
      RUTA_INVERTIDA = REVERSE(REPLACE(:RUTA_ADJUNTO, '\', '/'));
      POS_SEPARADOR = POSITION('/' IN :RUTA_INVERTIDA);
      IF (:POS_SEPARADOR > 1) THEN
        NOMBRE_ARCHIVO = RIGHT(:RUTA_ADJUNTO, :POS_SEPARADOR - 1);
      ELSE
        NOMBRE_ARCHIVO = :RUTA_ADJUNTO;
    END
  END

  SUSPEND;
END^

SET TERM ; ^
