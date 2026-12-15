-- Change: dm-sac-notif-email-inicio-gestion | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-18
-- SP de dataset de la plantilla de notificacion email INICIOGESTIONSAC (mensaje grabado en un estado
-- iniciado desde "Nuevo ingreso" o "Actualizar Gestion" de abm/sac). Lo consume el servicio de
-- notificaciones via PLANTILLAS_NOTIFICACIONES.COD_METODO_WEBSERVICE, no un formulario. Objeto nuevo.
-- Inverso: DROP PROCEDURE PROC_GET_DATOS_NOTIF_INICIO_REC;
--          (antes, borrar el webservice PROC_GET_DATOS_NOTIF_INICIO_REC y la plantilla que lo usa)

SET TERM ^ ;

/*
  Nombre:               PROC_GET_DATOS_NOTIF_INICIO_REC
  Descripcion:          Devuelve los datos de reemplazo de marcadores de la plantilla INICIOGESTIONSAC
                        para un mensaje de reclamo: cliente, email, numero de reclamo, categoria del
                        mensaje y su categoria padre, TIPO_SOLICITUD ("padre - categoria", o solo la
                        categoria si no tiene padre; en el SAC: Categoria - Subcategoria) y la fecha
                        del mensaje dd/mm/aaaa. Sin filas si el mensaje no pertenece a ningun reclamo.
  Ultima modificacion:  2026-11-18 - creacion
*/
CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_INICIO_REC (
    P_COD_MENSAJE_CLIENTE  INTEGER
)
RETURNS (
    COD_MENSAJE_CLIENTE  INTEGER,
    COD_RECLAMO          INTEGER,
    COD_CLIENTE          INTEGER,
    CLIENTE              VARCHAR(150),
    EMAIL                VARCHAR(100),
    CATEGORIA            VARCHAR(50),
    CATEGORIA_PADRE      VARCHAR(50),
    TIPO_SOLICITUD       VARCHAR(103),
    FECHA                VARCHAR(10)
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
         CM.CATEGORIA,
         CP.CATEGORIA,
         COALESCE(D.FECHA_ORDEN, M.FECHA_HORA)
  FROM MENSAJES_CLIENTES M
  INNER JOIN DET_RECLAMOS_CLIENTES D ON D.COD_MENSAJE_CLIENTE = M.COD_MENSAJE_CLIENTE
  INNER JOIN CLIENTES C              ON C.COD_CLIENTE = M.COD_CLIENTE
  LEFT  JOIN CAT_MENSAJE CM          ON CM.COD_CATEGORIA_MENSAJE = M.COD_CATEGORIA_MENSAJE
  LEFT  JOIN CAT_MENSAJE CP          ON CP.COD_CATEGORIA_MENSAJE = CM.COD_CAT_MENSAJE_PADRE
  WHERE M.COD_MENSAJE_CLIENTE = :P_COD_MENSAJE_CLIENTE
  INTO :COD_MENSAJE_CLIENTE, :COD_RECLAMO, :COD_CLIENTE, :CLIENTE, :EMAIL,
       :CATEGORIA, :CATEGORIA_PADRE, :FECHA_HORA;

  IF (:COD_MENSAJE_CLIENTE IS NULL) THEN
    EXIT;

  TIPO_SOLICITUD = IIF(:CATEGORIA_PADRE IS NULL, :CATEGORIA,
                       :CATEGORIA_PADRE || ' - ' || :CATEGORIA);

  FECHA = LPAD(EXTRACT(DAY   FROM :FECHA_HORA), 2, '0') || '/' ||
          LPAD(EXTRACT(MONTH FROM :FECHA_HORA), 2, '0') || '/' ||
          EXTRACT(YEAR FROM :FECHA_HORA);

  SUSPEND;
END^

SET TERM ; ^
