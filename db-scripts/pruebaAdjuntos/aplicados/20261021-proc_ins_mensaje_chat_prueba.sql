-- Change: ba-spike-chat-signalr-pruebaadjuntos
-- Tarea JKmate: #6421 -- Spike: chat en tiempo real (SignalR) con indicador de "escribiendo" en abm/pruebaAdjuntos
--
-- Alta de un mensaje de chat de prueba entre los dos usuarios fijos del spike. Invocado directo
-- por el webservice del formulario (contrato RESULTADO/MENSAJE_ERROR, firebird-conventions). Ver
-- design.md -- Decision "Persistencia de mensajes: tabla + 2 SPs nuevos".
-- Depende del script aplicado 20261021-mensajes_chat_prueba.sql (tabla + generador).

CREATE OR ALTER PROCEDURE PROC_INS_MENSAJE_CHAT_PRUEBA (
    P_COD_DESARROLLADOR_EMISOR INTEGER,
    P_COD_DESARROLLADOR_RECEP INTEGER,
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

    IF (:P_COD_DESARROLLADOR_EMISOR IS NULL OR :P_COD_DESARROLLADOR_RECEP IS NULL) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Falta indicar el emisor o el receptor del mensaje.';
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
            COD_MENSAJE_CHAT_PRUEBA, COD_DESARROLLADOR_EMISOR, COD_DESARROLLADOR_RECEP,
            MENSAJE, FECHA_HORA
        )
        VALUES (
            :V_COD_MENSAJE, :P_COD_DESARROLLADOR_EMISOR, :P_COD_DESARROLLADOR_RECEP,
            :P_MENSAJE, CURRENT_TIMESTAMP
        );
    END

    SUSPEND;
END
