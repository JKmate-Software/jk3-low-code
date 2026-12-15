-- Pedido directo del desarrollador (no hay change de OpenSpec): vista de notificaciones en
-- abm/pruebaAdjuntos (?notificaciones=1) para el usuario "asignado" al ticket -- como el
-- formulario todavia no tiene un mecanismo real de asignacion, el destinatario queda hardcodeado
-- a COD_USUARIO = 34 en el INSERT (PROC_INS_MENSAJE_CHAT_PRUEBA). Se agrega tambien el flag LEIDO
-- para poder marcar el check azul cuando el destinatario ya vio el mensaje dentro del chat.

ALTER TABLE MENSAJES_CHAT_PRUEBA ADD COD_USUARIO_DESTINATARIO INTEGER;
ALTER TABLE MENSAJES_CHAT_PRUEBA ADD LEIDO SMALLINT DEFAULT 0 NOT NULL;

COMMIT;

-- PROC_INS_MENSAJE_CHAT_PRUEBA: ahora graba el destinatario (hardcodeado a 34) y arranca LEIDO=0.
CREATE OR ALTER PROCEDURE PROC_INS_MENSAJE_CHAT_PRUEBA (
    P_COD_DESARROLLADOR_EMISOR INTEGER,
    P_NRO_TICKET INTEGER,
    P_MENSAJE VARCHAR(1000)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_COD_MENSAJE INTEGER;
BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = '';

    IF (:P_COD_DESARROLLADOR_EMISOR IS NULL OR :P_NRO_TICKET IS NULL) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Falta indicar el emisor o el numero de ticket.';
    END
    ELSE IF (:P_MENSAJE IS NULL OR TRIM(:P_MENSAJE) = '') THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El mensaje no puede estar vacio.';
    END
    ELSE
    BEGIN
        V_COD_MENSAJE = GEN_ID(GEN_MENSAJES_CHAT_PRUEBA, 1);

        INSERT INTO MENSAJES_CHAT_PRUEBA (
            COD_MENSAJE_CHAT_PRUEBA, COD_DESARROLLADOR_EMISOR, NRO_TICKET, MENSAJE, FECHA_HORA,
            COD_USUARIO_DESTINATARIO, LEIDO
        )
        VALUES (
            :V_COD_MENSAJE, :P_COD_DESARROLLADOR_EMISOR, :P_NRO_TICKET, :P_MENSAJE, CURRENT_TIMESTAMP,
            34, 0
        );
    END

    SUSPEND;
END
;

-- PROC_LIST_MENSAJES_CHAT_PRUEBA: suma LEIDO al resultado para poder pintar el check azul del lado
-- del emisor cuando el destinatario ya lo marco como visto.
CREATE OR ALTER PROCEDURE PROC_LIST_MENSAJES_CHAT_PRUEBA (
    P_NRO_TICKET INTEGER
)
RETURNS (
    COD_MENSAJE_CHAT_PRUEBA INTEGER,
    COD_DESARROLLADOR_EMISOR INTEGER,
    NRO_TICKET INTEGER,
    MENSAJE VARCHAR(1000),
    FECHA_HORA TIMESTAMP,
    LEIDO SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
    IF (:P_NRO_TICKET IS NULL) THEN
    BEGIN
        COD_MENSAJE_CHAT_PRUEBA = NULL;
        COD_DESARROLLADOR_EMISOR = NULL;
        NRO_TICKET = NULL;
        MENSAJE = NULL;
        FECHA_HORA = NULL;
        LEIDO = NULL;
        RESULTADO = 0;
        MENSAJE_ERROR = 'Falta indicar el numero de ticket.';
        SUSPEND;
        EXIT;
    END

    FOR
        SELECT M.COD_MENSAJE_CHAT_PRUEBA, M.COD_DESARROLLADOR_EMISOR, M.NRO_TICKET, M.MENSAJE, M.FECHA_HORA, M.LEIDO
        FROM MENSAJES_CHAT_PRUEBA M
        WHERE M.NRO_TICKET = :P_NRO_TICKET
        ORDER BY M.FECHA_HORA
        INTO :COD_MENSAJE_CHAT_PRUEBA, :COD_DESARROLLADOR_EMISOR, :NRO_TICKET, :MENSAJE, :FECHA_HORA, :LEIDO
    DO
    BEGIN
        RESULTADO = 1;
        MENSAJE_ERROR = NULL;
        SUSPEND;
    END
END
;

-- Nueva: marca como leidos todos los mensajes pendientes de un ticket para un destinatario puntual
-- (se llama cuando ese usuario esta viendo el chat del ticket y le llega un mensaje nuevo).
CREATE OR ALTER PROCEDURE PROC_MARCAR_LEIDO_CHAT_PRUEBA (
    P_NRO_TICKET INTEGER,
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = '';

    IF (:P_NRO_TICKET IS NULL OR :P_COD_USUARIO IS NULL) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Falta indicar el ticket o el usuario.';
    END
    ELSE
    BEGIN
        UPDATE MENSAJES_CHAT_PRUEBA
        SET LEIDO = 1
        WHERE NRO_TICKET = :P_NRO_TICKET
          AND COD_USUARIO_DESTINATARIO = :P_COD_USUARIO
          AND LEIDO = 0;
    END

    SUSPEND;
END
;

-- Nueva: listado de notificaciones (mensajes no leidos) para un usuario destinatario puntual --
-- usada por la vista ?notificaciones=1 de abm/pruebaAdjuntos.
CREATE OR ALTER PROCEDURE PROC_GET_NOTIFICACIONES_CHAT_PRUEBA (
    P_COD_USUARIO INTEGER
)
RETURNS (
    COD_MENSAJE_CHAT_PRUEBA INTEGER,
    NRO_TICKET INTEGER,
    NOMBRE_EMISOR VARCHAR(100),
    MENSAJE VARCHAR(1000),
    FECHA_HORA TIMESTAMP,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
    IF (:P_COD_USUARIO IS NULL) THEN
    BEGIN
        COD_MENSAJE_CHAT_PRUEBA = NULL;
        NRO_TICKET = NULL;
        NOMBRE_EMISOR = NULL;
        MENSAJE = NULL;
        FECHA_HORA = NULL;
        RESULTADO = 0;
        MENSAJE_ERROR = 'Falta indicar el usuario.';
        SUSPEND;
        EXIT;
    END

    FOR
        SELECT M.COD_MENSAJE_CHAT_PRUEBA, M.NRO_TICKET, D.NOMBRE, M.MENSAJE, M.FECHA_HORA
        FROM MENSAJES_CHAT_PRUEBA M
        LEFT JOIN DESARROLLADORES D ON D.COD_DESARROLLADOR = M.COD_DESARROLLADOR_EMISOR
        WHERE M.COD_USUARIO_DESTINATARIO = :P_COD_USUARIO
          AND M.LEIDO = 0
        ORDER BY M.FECHA_HORA DESC
        INTO :COD_MENSAJE_CHAT_PRUEBA, :NRO_TICKET, :NOMBRE_EMISOR, :MENSAJE, :FECHA_HORA
    DO
    BEGIN
        RESULTADO = 1;
        MENSAJE_ERROR = NULL;
        SUSPEND;
    END
END
;
