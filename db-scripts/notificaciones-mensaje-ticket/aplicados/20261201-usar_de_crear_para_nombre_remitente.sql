-- Change OpenSpec: ba-formulario-notificaciones-portal
-- Corrección sobre el ajuste anterior de NOMBRE_REMITENTE: el join anterior
-- (USUARIOS.COD_CLIENTE -> CLIENTES) asumía que la cuenta de portal del cliente tiene
-- USUARIOS.COD_CLIENTE poblado -- en la práctica, las cuentas de portal de prueba (ej.
-- PRUEBASTICKET) tienen USUARIOS.COD_CLIENTE NULL, así que seguía cayendo a U.NOMBRE
-- ("PRUEBAS TICKETS") en vez de mostrar el cliente real ("no vale FUTURO S.A.").
--
-- El flag correcto para distinguir remitente interno vs. cliente es USUARIOS.DE_CREAR (1 = usuario
-- de la empresa/staff, 0 = cuenta de portal/cliente -- mismo campo que ya usa
-- urlTicketNotifCampana() en plantilla.js de "Portal de Tickets" para la navegación admin/cliente).
-- Cuando DE_CREAR = 0, el nombre correcto es el del CLIENTE DEL MENSAJE
-- (MENSAJES_CLIENTES.COD_CLIENTE -> CLIENTES.NOMBRE, no USUARIOS.COD_CLIENTE) -- verificado con
-- datos reales: M.COD_CLIENTE = 501870 -> CLIENTES.NOMBRE = "no vale FUTURO S.A." para el mensaje
-- de PRUEBASTICKET, mientras que para YANINAN (DE_CREAR = 1, alias de staff "Atención Clientes
-- Test") se sigue mostrando U.NOMBRE sin cambios.
--
-- Verificación de consumidores: mismos dos de siempre (plantilla.js de "Portal de Tickets" y
-- 170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js), por nombre de columna -- riesgo BAJO.

SET TERM ^ ;

/*
Nombre: PROC_LIST_NOTIF_MSJ_TICKET
Descripción: Lista notificaciones del destinatario actual, con el ticket (número y título), el tipo
  (TIPO_NOTIF/DESCRIPCION_TIPO_NOTIF) y, según el tipo, quien mandó el mensaje (NOMBRE_REMITENTE +
  COLOR_REMITENTE, solo tipo 1 -- si el remitente es staff (USUARIOS.DE_CREAR = 1), su nombre y
  color de perfil; si es una cuenta de cliente (DE_CREAR = 0), el nombre del CLIENTE del mensaje,
  sin color) o el estado nuevo (ESTADO_NUEVO, solo tipo 2).
  P_INCLUIR_VISTAS = 0 (default): solo no vistas (VISTA = 0), sin tope de filas (campanita).
  P_INCLUIR_VISTAS = 1: vistas y no vistas, con tope de 100 filas (abm/notificaciones).
Última modificación: 2026-12-01 -- NOMBRE_REMITENTE/COLOR_REMITENTE usan USUARIOS.DE_CREAR para
  distinguir remitente staff vs. cliente, resolviendo el nombre del cliente vía
  MENSAJES_CLIENTES.COD_CLIENTE en vez de USUARIOS.COD_CLIENTE
  (change ba-formulario-notificaciones-portal)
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
        CASE WHEN U.DE_CREAR = 1 THEN U.NOMBRE ELSE COALESCE(CLI.NOMBRE, U.NOMBRE) END,
        CASE WHEN U.DE_CREAR = 1 THEN U.COLOR_PERFIL_JK ELSE NULL END,
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA
      FROM NOTIF_MENSAJE_TICKET N
      JOIN RECLAMOS R ON R.COD_RECLAMO = N.COD_RECLAMO
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      LEFT JOIN CLIENTES CLI ON CLI.COD_CLIENTE = M.COD_CLIENTE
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
        CASE WHEN U.DE_CREAR = 1 THEN U.NOMBRE ELSE COALESCE(CLI.NOMBRE, U.NOMBRE) END,
        CASE WHEN U.DE_CREAR = 1 THEN U.COLOR_PERFIL_JK ELSE NULL END,
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA
      FROM NOTIF_MENSAJE_TICKET N
      JOIN RECLAMOS R ON R.COD_RECLAMO = N.COD_RECLAMO
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      LEFT JOIN CLIENTES CLI ON CLI.COD_CLIENTE = M.COD_CLIENTE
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
