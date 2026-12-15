-- Change OpenSpec: ba-formulario-notificaciones-portal
-- Modificación retrocompatible de PROC_LIST_NOTIF_MSJ_TICKET para alimentar la grilla nueva
-- abm/notificaciones (historial completo, vistas y no vistas) sin tocar el comportamiento que ya
-- consume la campanita de Portal de Tickets. Ver design.md -- Decisions.
--
-- Verificación de consumidores antes de este script:
-- PROC_LIST_NOTIF_MSJ_TICKET hoy lo consume plantilla.js de "Portal de Tickets"
-- (cargarListadoDropdownCampana()), que NO pasa el parámetro nuevo (usa el DEFAULT = 0) y accede a
-- los resultados por nombre de columna, nunca posicional -- agregar un parámetro con DEFAULT y una
-- columna de salida nueva al final es riesgo BAJO, no rompe este consumidor.

SET TERM ^ ;

/*
Nombre: PROC_LIST_NOTIF_MSJ_TICKET
Descripción: Lista notificaciones del destinatario actual, con el ticket, el tipo
  (TIPO_NOTIF/DESCRIPCION_TIPO_NOTIF) y, según el tipo, el nombre de quien mandó el mensaje
  (NOMBRE_REMITENTE, solo tipo 1) o el estado nuevo (ESTADO_NUEVO, solo tipo 2).
  P_INCLUIR_VISTAS = 0 (default): comportamiento idéntico al de antes de este script -- solo
  notificaciones no vistas (VISTA = 0), sin tope de filas (usado por la campanita de Portal de
  Tickets, que no pasa este parámetro).
  P_INCLUIR_VISTAS = 1: trae vistas y no vistas, con un tope de 100 filas (las más recientes por
  FECHA_HORA) para no colapsar la grilla con un historial sin límite (usado por abm/notificaciones).
  Agrega la columna de salida VISTA (0/1) para que el cliente pueda distinguir el estado.
Última modificación: 2026-12-01 -- agregar P_INCLUIR_VISTAS/columna VISTA/tope de 100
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
    COD_MENSAJE_CLIENTE INTEGER,
    NOMBRE_REMITENTE VARCHAR(100),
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
    COD_MENSAJE_CLIENTE = NULL;
    NOMBRE_REMITENTE = NULL;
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
        N.COD_NOTIF_MENSAJE_TICKET, N.COD_RECLAMO, N.COD_MENSAJE_CLIENTE,
        COALESCE(U.ALIAS, U.NOMBRE), N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA,
        N.VISTA
      FROM NOTIF_MENSAJE_TICKET N
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      JOIN TIPO_NOTIF_TICKET T ON T.COD_TIPO_NOTIF = N.TIPO_NOTIF
      WHERE (:P_COD_USUARIO IS NOT NULL AND N.COD_USUARIO_DESTINO = :P_COD_USUARIO)
        OR (:P_COD_CLIENTE IS NOT NULL AND N.COD_CLIENTE_DESTINO = :P_COD_CLIENTE)
      ORDER BY N.FECHA_HORA DESC
      INTO :COD_NOTIF_MENSAJE_TICKET, :COD_RECLAMO, :COD_MENSAJE_CLIENTE, :NOMBRE_REMITENTE,
        :TIPO_NOTIF, :DESCRIPCION_TIPO_NOTIF, :ESTADO_NUEVO, :FECHA_HORA, :VISTA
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
      SELECT N.COD_NOTIF_MENSAJE_TICKET, N.COD_RECLAMO, N.COD_MENSAJE_CLIENTE,
        COALESCE(U.ALIAS, U.NOMBRE), N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA,
        N.VISTA
      FROM NOTIF_MENSAJE_TICKET N
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      JOIN TIPO_NOTIF_TICKET T ON T.COD_TIPO_NOTIF = N.TIPO_NOTIF
      WHERE N.VISTA = 0
        AND ((:P_COD_USUARIO IS NOT NULL AND N.COD_USUARIO_DESTINO = :P_COD_USUARIO)
          OR (:P_COD_CLIENTE IS NOT NULL AND N.COD_CLIENTE_DESTINO = :P_COD_CLIENTE))
      ORDER BY N.FECHA_HORA DESC
      INTO :COD_NOTIF_MENSAJE_TICKET, :COD_RECLAMO, :COD_MENSAJE_CLIENTE, :NOMBRE_REMITENTE,
        :TIPO_NOTIF, :DESCRIPCION_TIPO_NOTIF, :ESTADO_NUEVO, :FECHA_HORA, :VISTA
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
