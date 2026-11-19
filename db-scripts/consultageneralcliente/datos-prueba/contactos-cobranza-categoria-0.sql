-- Fixture descartable (datos-prueba/, fuera del flujo de pendientes/aplicados).
-- Change: amo-consultageneralcliente-contactos-cobranza-usuario-agenda (tarea #6653, ticket #75235).
-- Base: DESARROLLO solamente.
--
-- Reproduce en DESARROLLO el caso de Desarrollo Urbano de Tepic: una categoría de gestión de cobranza
-- con COD_CATEGORIA_MENSAJE = 0 que tiene una agenda configurada. En DESARROLLO la categoría 0 es
-- "SISTEMA" con GESTION_COBRANZA = 0 y CAT_MENSAJE_AGENDA_EVENTOS está vacía (relevado el 2026-11-04).
-- La agenda 1 ("CENTRAL DE SERVICIOS") es pública (PUBLICO = 1), así que
-- PROC_GET_AGENDA_EVENTOS_X_CAT(0, ...) la devuelve para cualquier usuario.
--
-- Inverso (correr al terminar las pruebas):
--   DELETE FROM CAT_MENSAJE_AGENDA_EVENTOS WHERE COD_CATEGORIA_MENSAJE = 0 AND COD_AGENDA_EVENTO = 1;
--   UPDATE CAT_MENSAJE SET GESTION_COBRANZA = 0 WHERE COD_CATEGORIA_MENSAJE = 0;
-- Los MENSAJES_CLIENTES / EVENTOS que se graben durante la prueba quedan como datos del cliente de
-- prueba; borrarlos solo si molestan, filtrando por COD_CLIENTE y FECHA_HORA de la prueba.

UPDATE CAT_MENSAJE SET GESTION_COBRANZA = 1 WHERE COD_CATEGORIA_MENSAJE = 0;

UPDATE OR INSERT INTO CAT_MENSAJE_AGENDA_EVENTOS (COD_CATEGORIA_MENSAJE, COD_AGENDA_EVENTO)
VALUES (0, 1)
MATCHING (COD_CATEGORIA_MENSAJE, COD_AGENDA_EVENTO);
