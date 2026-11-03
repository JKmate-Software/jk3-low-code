-- Change: dm-ticket-69158-causa-nro-pedido-modif-config | Task: 9.5 | Server: manual | Aplicado: 2026-10-20
-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158) | Task: 9.5
-- Cambio pedido por el cliente (2026-10-20): paso 2 de 2 sobre LOG_MODIF_CONFIGS. Quita la columna
-- de texto libre CAUSA y su CHECK, reemplazados por COD_CATEGORIA_MENSAJE (script 04).
-- Requiere 05 y 06 aplicados (hasta entonces los SPs usan CAUSA y Firebird no deja borrarla).
-- DESTRUCTIVO. Respaldo: rollback/20261020-04-07-log-modif-configs-cat-mensaje-rollback.sql.

ALTER TABLE LOG_MODIF_CONFIGS DROP CONSTRAINT CHK_LOG_MODIF_CONFIGS_CAUSA;

ALTER TABLE LOG_MODIF_CONFIGS DROP CAUSA;
