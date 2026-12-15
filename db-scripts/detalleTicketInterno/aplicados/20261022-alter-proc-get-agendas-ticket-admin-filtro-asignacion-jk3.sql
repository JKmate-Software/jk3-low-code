-- Change: ba-unificar-paneles-agenda-mistareas-detalleticket
-- Tasks: 3.1 (misTareas) y 4.1 (detalleTicket)
--
-- Agrega a PROC_GET_AGENDAS_TICKET_ADMIN:
--   - Columnas de salida nuevas: COD_ASIGNACION_JK3 y COLOR_PERFIL_JK (ya existen en el origen:
--     EVENTOS.COD_ASIGNACION_JK3 y USUARIOS.COLOR_PERFIL_JK vía el join ya existente a UA).
--   - Parámetros de entrada nuevos, ambos opcionales (default NULL, compatibles con la llamada
--     actual de detalleTicketInterno que solo pasa P_COD_RECLAMO):
--       - P_COD_ASIGNACION_JK3: si viene informado, filtra solo agendas de esa tarea JK3
--         (uso: misTareas).
--       - P_SOLO_SIN_ASIGNACION_JK3: si viene en 1, filtra solo agendas SIN tarea JK3 asociada
--         (uso: detalleTicket, vista del cliente).
--     Si ambos son NULL (caso actual de detalleTicketInterno), no se aplica ningún filtro extra y
--     el comportamiento es idéntico al de hoy.
--
-- Sin impacto en otros objetos: get_dependencies confirmó que PROC_GET_AGENDAS_TICKET_ADMIN no
-- tiene otros procedures/triggers/vistas que dependan de él (usedBy vacío).
--
-- Aplicado: 2026-10-22, ejecutado manualmente por el desarrollador (confirmado en el chat).
-- Verificado post-aplicación con extract_ddl contra la base: firma y cuerpo coinciden con lo
-- propuesto.

CREATE OR ALTER PROCEDURE PROC_GET_AGENDAS_TICKET_ADMIN (
    P_COD_RECLAMO INTEGER,
    P_COD_ASIGNACION_JK3 INTEGER = NULL,
    P_SOLO_SIN_ASIGNACION_JK3 SMALLINT = NULL
)
RETURNS (
    ESTA_AGENDADO SMALLINT,
    COD_EVENTO INTEGER,
    COD_AGENDA INTEGER,
    EVENTO VARCHAR(70),
    DESCRIPCION BLOB SUB_TYPE TEXT,
    FECHA_EVENTO TIMESTAMP,
    FECHA_HASTA TIMESTAMP,
    TODO_DIA SMALLINT,
    REALIZADO SMALLINT,
    COD_USUARIO_AGENDA INTEGER,
    USUARIO_AGENDA VARCHAR(100),
    COD_USUARIO_CREADOR INTEGER,
    USUARIO_CREADOR VARCHAR(100),
    COD_MENSAJE_CLIENTE INTEGER,
    FECHA_MENSAJE TIMESTAMP,
    COD_ASIGNACION_JK3 INTEGER,
    COLOR_PERFIL_JK VARCHAR(7)
)
AS
DECLARE VARIABLE V_CANTIDAD INTEGER;
BEGIN
  SELECT COUNT(*)
  FROM EVENTOS E
  WHERE E.COD_RECLAMO = :P_COD_RECLAMO
  INTO :V_CANTIDAD;

  IF (COALESCE(:V_CANTIDAD, 0) = 0) THEN
  BEGIN
    ESTA_AGENDADO = 0;
    COD_EVENTO = NULL;
    COD_AGENDA = NULL;
    EVENTO = NULL;
    DESCRIPCION = NULL;
    FECHA_EVENTO = NULL;
    FECHA_HASTA = NULL;
    TODO_DIA = NULL;
    REALIZADO = NULL;
    COD_USUARIO_AGENDA = NULL;
    USUARIO_AGENDA = NULL;
    COD_USUARIO_CREADOR = NULL;
    USUARIO_CREADOR = NULL;
    COD_MENSAJE_CLIENTE = NULL;
    FECHA_MENSAJE = NULL;
    COD_ASIGNACION_JK3 = NULL;
    COLOR_PERFIL_JK = NULL;
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT
      E.COD_EVENTO,
      E.COD_AGENDA,
      E.EVENTO,
      E.DESCRIPCION,
      E.FECHA_EVENTO,
      E.FECHA_HASTA,
      E.TODO_DIA,
      E.REALIZADO,
      UA.COD_USUARIO,
      COALESCE(UA.NOMBRE, UA.ALIAS),
      E.COD_USUARIO_CREADOR,
      COALESCE(U.NOMBRE, U.ALIAS),
      (
        SELECT FIRST 1 M.COD_MENSAJE_CLIENTE
        FROM MENSAJES_CLIENTES M
        WHERE M.COD_EVENTO = E.COD_EVENTO
        ORDER BY M.FECHA_HORA DESC, M.COD_MENSAJE_CLIENTE DESC
      ),
      (
        SELECT FIRST 1 M.FECHA_HORA
        FROM MENSAJES_CLIENTES M
        WHERE M.COD_EVENTO = E.COD_EVENTO
        ORDER BY M.FECHA_HORA DESC, M.COD_MENSAJE_CLIENTE DESC
      ),
      E.COD_ASIGNACION_JK3,
      UA.COLOR_PERFIL_JK
    FROM EVENTOS E
    LEFT JOIN USUARIOS U
      ON U.COD_USUARIO = E.COD_USUARIO_CREADOR
    LEFT JOIN USUARIOS UA
      ON UA.COD_AGENDA_EVENTO = E.COD_AGENDA
    WHERE E.COD_RECLAMO = :P_COD_RECLAMO
      AND (:P_COD_ASIGNACION_JK3 IS NULL OR E.COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3)
      AND (
        COALESCE(:P_SOLO_SIN_ASIGNACION_JK3, 0) = 0
        OR E.COD_ASIGNACION_JK3 IS NULL
      )
    ORDER BY E.FECHA_EVENTO, E.COD_EVENTO
    INTO :COD_EVENTO,
         :COD_AGENDA,
         :EVENTO,
         :DESCRIPCION,
         :FECHA_EVENTO,
         :FECHA_HASTA,
         :TODO_DIA,
         :REALIZADO,
         :COD_USUARIO_AGENDA,
         :USUARIO_AGENDA,
         :COD_USUARIO_CREADOR,
         :USUARIO_CREADOR,
         :COD_MENSAJE_CLIENTE,
         :FECHA_MENSAJE,
         :COD_ASIGNACION_JK3,
         :COLOR_PERFIL_JK
  DO
  BEGIN
    ESTA_AGENDADO = 1;
    SUSPEND;
  END
END
