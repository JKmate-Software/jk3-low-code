-- Change: ba-spike-chat-signalr-pruebaadjuntos
-- Tarea JKmate: #6421 -- Spike: chat en tiempo real (SignalR) con indicador de "escribiendo" en abm/pruebaAdjuntos
--
-- Tabla minima para persistir los mensajes del chat de prueba entre los dos usuarios fijos del
-- spike (COD_DESARROLLADOR 17042111 y 170421). Ver design.md -- Decision "Persistencia de
-- mensajes: tabla + 2 SPs nuevos".

CREATE TABLE MENSAJES_CHAT_PRUEBA (
  COD_MENSAJE_CHAT_PRUEBA   INTEGER NOT NULL,
  COD_DESARROLLADOR_EMISOR  INTEGER NOT NULL,
  COD_DESARROLLADOR_RECEP   INTEGER NOT NULL,
  MENSAJE                   VARCHAR(1000) NOT NULL,
  FECHA_HORA                TIMESTAMP NOT NULL,
  CONSTRAINT PK_MENSAJES_CHAT_PRUEBA PRIMARY KEY (COD_MENSAJE_CHAT_PRUEBA)
);

CREATE GENERATOR GEN_MENSAJES_CHAT_PRUEBA;
