-- Change OpenSpec: ba-formulario-notificaciones-portal
-- Ajustes pedidos por el desarrollador sobre PROC_LIST_NOTIF_MSJ_TICKET, ya en uso por
-- abm/notificaciones y la campanita de "Portal de Tickets":
-- 1) NOMBRE_REMITENTE usaba COALESCE(U.ALIAS, U.NOMBRE) -- mostraba el alias (ej. "BAUTISTAR") en
--    vez del nombre completo. Además, cuando el mensaje lo mandó un cliente desde el portal, el
--    USUARIO real detrás de ese mensaje es una cuenta de portal genérica (ej. "PRUEBAS TICKETS",
--    USUARIOS.COD_CLIENTE informado) -- en ese caso corresponde mostrar el nombre del CLIENTE
--    (ej. "FUTURO S.A."), no el de esa cuenta de portal. Pasa a
--    COALESCE(CLI.NOMBRE, U.NOMBRE) vía el nuevo join USUARIOS.COD_CLIENTE -> CLIENTES.
-- 2) Se agrega TITULO_TICKET (RECLAMOS.TITULO) a la salida, para que abm/notificaciones pueda
--    mostrar el título del ticket además del número (join nuevo contra RECLAMOS).
-- 3) Se agrega COLOR_REMITENTE (USUARIOS.COLOR_PERFIL_JK) a la salida -- NULL cuando el remitente
--    resuelto es un cliente (no tiene color de perfil), para que el front-end arme un avatar con
--    inicial + color (fallback a un color default cuando viene NULL).
--
-- Verificación de consumidores antes de este script: mismos dos consumidores ya identificados en
-- 20261201-modificar_proc_list_notif_msj_ticket.sql (plantilla.js de "Portal de Tickets" y
-- 170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js) -- ambos acceden a los resultados por
-- nombre de columna, nunca posicional, y ninguno de los dos usa el alias explícitamente ni se ve
-- afectado por agregar columnas de salida nuevas al final -- riesgo BAJO.

SET TERM ^ ;

/*
Nombre: PROC_LIST_NOTIF_MSJ_TICKET
Descripción: Lista notificaciones del destinatario actual, con el ticket (número y título), el tipo
  (TIPO_NOTIF/DESCRIPCION_TIPO_NOTIF) y, según el tipo, el nombre completo de quien mandó el mensaje
  (NOMBRE_REMITENTE -- nombre del cliente si el remitente es una cuenta de portal vinculada a un
  cliente, si no el nombre del usuario interno --, más COLOR_REMITENTE para armar su avatar, solo
  tipo 1) o el estado nuevo (ESTADO_NUEVO, solo tipo 2).
  P_INCLUIR_VISTAS = 0 (default): solo no vistas (VISTA = 0), sin tope de filas (campanita).
  P_INCLUIR_VISTAS = 1: vistas y no vistas, con tope de 100 filas (abm/notificaciones).
Última modificación: 2026-12-01 -- NOMBRE_REMITENTE prioriza el nombre del cliente sobre la cuenta
  de portal + columnas TITULO_TICKET/COLOR_REMITENTE nuevas (change ba-formulario-notificaciones-portal)
*/
CREATE OR ALTER PROCEDURE PROC_LIST_NOTIF_MSJ_TICKET (
    P_COD_USUARIO INTEGER,
    P_COD_CLIENTE INTEGER,
    P_INCLUIR_VISTAS SMALLINT DEFAULT 0
)
RETURNS (
    COD_NOTIF_MENSAJE_TICKET INTEGER,
    COD_RECLAMO INTEGER,
    TITULO_TICKET VARCHAR(200),
    COD_MENSAJE_CLIENTE INTEGER,
    NOMBRE_REMITENTE VARCHAR(100),
    COLOR_REMITENTE VARCHAR(7),
    TIPO_NOTIF SMALLINT,
    DESCRIPCION_TIPO_NOTIF VARCHAR(50),
    ESTADO_NUEVO VARCHAR(50),
    FECHA_HORA TIMESTAMP,
    VISTA SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  IF (:P_COD_USUARIO IS NULL AND :P_COD_CLIENTE IS NULL) THEN
  BEGIN
    COD_NOTIF_MENSAJE_TICKET = NULL;
    COD_RECLAMO = NULL;
    TITULO_TICKET = NULL;
    COD_MENSAJE_CLIENTE = NULL;
    NOMBRE_REMITENTE = NULL;
    COLOR_REMITENTE = NULL;
    TIPO_NOTIF = NULL;
    DESCRIPCION_TIPO_NOTIF = NULL;
    ESTADO_NUEVO = NULL;
    FECHA_HORA = NULL;
    VISTA = NULL;
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe informar el usuario y/o el cliente.';
    SUSPEND;
    EXIT;
  END

  IF (:P_INCLUIR_VISTAS = 1) THEN
  BEGIN
    FOR
      SELECT FIRST 100
        N.COD_NOTIF_MENSAJE_TICKET, N.COD_RECLAMO, R.TITULO, N.COD_MENSAJE_CLIENTE,
        COALESCE(CLI.NOMBRE, U.NOMBRE), U.COLOR_PERFIL_JK,
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA
      FROM NOTIF_MENSAJE_TICKET N
      JOIN RECLAMOS R ON R.COD_RECLAMO = N.COD_RECLAMO
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      LEFT JOIN CLIENTES CLI ON CLI.COD_CLIENTE = U.COD_CLIENTE
      JOIN TIPO_NOTIF_TICKET T ON T.COD_TIPO_NOTIF = N.TIPO_NOTIF
      WHERE (:P_COD_USUARIO IS NOT NULL AND N.COD_USUARIO_DESTINO = :P_COD_USUARIO)
        OR (:P_COD_CLIENTE IS NOT NULL AND N.COD_CLIENTE_DESTINO = :P_COD_CLIENTE)
      ORDER BY N.FECHA_HORA DESC
      INTO :COD_NOTIF_MENSAJE_TICKET, :COD_RECLAMO, :TITULO_TICKET, :COD_MENSAJE_CLIENTE,
        :NOMBRE_REMITENTE, :COLOR_REMITENTE, :TIPO_NOTIF, :DESCRIPCION_TIPO_NOTIF, :ESTADO_NUEVO,
        :FECHA_HORA, :VISTA
    DO
    BEGIN
      RESULTADO = 1;
      MENSAJE_ERROR = NULL;
      SUSPEND;
    END
  END
  ELSE
  BEGIN
    FOR
      SELECT N.COD_NOTIF_MENSAJE_TICKET, N.COD_RECLAMO, R.TITULO, N.COD_MENSAJE_CLIENTE,
        COALESCE(CLI.NOMBRE, U.NOMBRE), U.COLOR_PERFIL_JK,
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA
      FROM NOTIF_MENSAJE_TICKET N
      JOIN RECLAMOS R ON R.COD_RECLAMO = N.COD_RECLAMO
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      LEFT JOIN CLIENTES CLI ON CLI.COD_CLIENTE = U.COD_CLIENTE
      JOIN TIPO_NOTIF_TICKET T ON T.COD_TIPO_NOTIF = N.TIPO_NOTIF
      WHERE N.VISTA = 0
        AND ((:P_COD_USUARIO IS NOT NULL AND N.COD_USUARIO_DESTINO = :P_COD_USUARIO)
          OR (:P_COD_CLIENTE IS NOT NULL AND N.COD_CLIENTE_DESTINO = :P_COD_CLIENTE))
      ORDER BY N.FECHA_HORA DESC
      INTO :COD_NOTIF_MENSAJE_TICKET, :COD_RECLAMO, :TITULO_TICKET, :COD_MENSAJE_CLIENTE,
        :NOMBRE_REMITENTE, :COLOR_REMITENTE, :TIPO_NOTIF, :DESCRIPCION_TIPO_NOTIF, :ESTADO_NUEVO,
        :FECHA_HORA, :VISTA
    DO
    BEGIN
      RESULTADO = 1;
      MENSAJE_ERROR = NULL;
      SUSPEND;
    END
  END
END
^

SET TERM ; ^
