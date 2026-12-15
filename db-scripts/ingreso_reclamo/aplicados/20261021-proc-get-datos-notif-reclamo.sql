-- Change: dm-plantilla-email-alta-reclamo-autogestion | Task: 1.2 | Server: manual | Aplicado: 2026-10-21
-- Change: dm-plantilla-email-alta-reclamo-autogestion
-- SP de datos para la plantilla de notificacion email ALTARECLAMOAUTG (alta de solicitud desde
-- autogestion, abm/ingreso_reclamo). Devuelve los campos que reemplazan los marcadores [..] de la
-- plantilla. Objeto nuevo: no modifica ningun SP existente.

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

SET TERM ; ^
