-- Change: ba-spike-chat-signalr-pruebaadjuntos
-- Tarea JKmate: #6421 -- Spike: chat en tiempo real (SignalR) con indicador de "escribiendo" en abm/pruebaAdjuntos
--
-- Lista los mensajes de chat de prueba entre los dos usuarios fijos del spike, ordenados por
-- FECHA_HORA ascendente. Invocado directo por el webservice del formulario (contrato
-- RESULTADO/MENSAJE_ERROR repetido en cada fila, mismo patron que otros PROC_LIST_* del
-- ecosistema cuando aplican el contrato de error). Ver design.md -- Decision "Persistencia de
-- mensajes: tabla + 2 SPs nuevos".
-- Depende del script aplicado 20261021-mensajes_chat_prueba.sql (tabla + generador).

CREATE OR ALTER PROCEDURE PROC_LIST_MENSAJES_CHAT_PRUEBA (
    P_COD_DESARROLLADOR_A INTEGER,
    P_COD_DESARROLLADOR_B INTEGER
)
RETURNS (
    COD_MENSAJE_CHAT_PRUEBA INTEGER,
    COD_DESARROLLADOR_EMISOR INTEGER,
    COD_DESARROLLADOR_RECEP INTEGER,
    MENSAJE VARCHAR(1000),
    FECHA_HORA TIMESTAMP,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
    IF (:P_COD_DESARROLLADOR_A IS NULL OR :P_COD_DESARROLLADOR_B IS NULL) THEN
    BEGIN
        COD_MENSAJE_CHAT_PRUEBA = NULL;
        COD_DESARROLLADOR_EMISOR = NULL;
        COD_DESARROLLADOR_RECEP = NULL;
        MENSAJE = NULL;
        FECHA_HORA = NULL;
        RESULTADO = 0;
        MENSAJE_ERROR = 'Faltan indicar los dos usuarios del chat.';
        SUSPEND;
        EXIT;
    END

    FOR
        SELECT M.COD_MENSAJE_CHAT_PRUEBA, M.COD_DESARROLLADOR_EMISOR, M.COD_DESARROLLADOR_RECEP,
            M.MENSAJE, M.FECHA_HORA
        FROM MENSAJES_CHAT_PRUEBA M
        WHERE (M.COD_DESARROLLADOR_EMISOR = :P_COD_DESARROLLADOR_A AND M.COD_DESARROLLADOR_RECEP = :P_COD_DESARROLLADOR_B)
           OR (M.COD_DESARROLLADOR_EMISOR = :P_COD_DESARROLLADOR_B AND M.COD_DESARROLLADOR_RECEP = :P_COD_DESARROLLADOR_A)
        ORDER BY M.FECHA_HORA
        INTO :COD_MENSAJE_CHAT_PRUEBA, :COD_DESARROLLADOR_EMISOR, :COD_DESARROLLADOR_RECEP,
             :MENSAJE, :FECHA_HORA
    DO
    BEGIN
        RESULTADO = 1;
        MENSAJE_ERROR = NULL;
        SUSPEND;
    END
END
