-- Change: ba-spike-chat-signalr-pruebaadjuntos
-- Pivote pedido por el desarrollador en vivo durante la prueba del spike: el chat pasa a ser por
-- NRO_TICKET (cualquier ticket, N usuarios conectados a esa misma sesion de ticket) en vez de un
-- par fijo de 2 usuarios (COD_DESARROLLADOR_EMISOR/RECEP). Se agrega NRO_TICKET y se saca el
-- NOT NULL de COD_DESARROLLADOR_RECEP (ya no aplica un destinatario puntual en un chat grupal).

ALTER TABLE MENSAJES_CHAT_PRUEBA ADD NRO_TICKET INTEGER;
ALTER TABLE MENSAJES_CHAT_PRUEBA ALTER COLUMN COD_DESARROLLADOR_RECEP DROP NOT NULL;
