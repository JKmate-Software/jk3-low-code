-- Change: ba-spike-chat-signalr-pruebaadjuntos
-- Pivote a chat por NRO_TICKET (ver 20261022-alter-mensajes_chat_prueba-nro_ticket.sql): se
-- reemplaza P_COD_DESARROLLADOR_RECEP por P_NRO_TICKET. P_COD_DESARROLLADOR_EMISOR se mantiene
-- (sigue haciendo falta para distinguir "mio" vs "del otro" al pintar las burbujas).
-- Requiere que el script de ALTER TABLE ya haya corrido antes.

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
            COD_MENSAJE_CHAT_PRUEBA, COD_DESARROLLADOR_EMISOR, NRO_TICKET, MENSAJE, FECHA_HORA
        )
        VALUES (
            :V_COD_MENSAJE, :P_COD_DESARROLLADOR_EMISOR, :P_NRO_TICKET, :P_MENSAJE, CURRENT_TIMESTAMP
        );
    END

    SUSPEND;
END
