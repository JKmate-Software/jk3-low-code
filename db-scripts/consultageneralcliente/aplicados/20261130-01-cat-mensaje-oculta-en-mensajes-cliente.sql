-- Change: dm-ticket-75480-ocultar-cat-mensajes-cliente | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: dm-ticket-75480-ocultar-cat-mensajes-cliente | Tarea JKmate #6975 | Ticket JKmate #75480
-- Objeto: CAT_MENSAJE, columna nueva OCULTA_EN_MENSAJES_CLIENTE (1 = sus mensajes no se muestran en PROC_GET_MENSAJES_CLIENTES).
-- Deja todas las categorías existentes en 0 (Firebird 3 no completa el default en filas existentes).
-- Inverso (reaplicar antes el rollback de PROC_GET_MENSAJES_CLIENTES, que deja de referenciar la columna):
--   ALTER TABLE CAT_MENSAJE DROP OCULTA_EN_MENSAJES_CLIENTE;

ALTER TABLE CAT_MENSAJE ADD OCULTA_EN_MENSAJES_CLIENTE SMALLINT DEFAULT 0;

UPDATE CAT_MENSAJE SET OCULTA_EN_MENSAJES_CLIENTE = 0 WHERE OCULTA_EN_MENSAJES_CLIENTE IS NULL;
