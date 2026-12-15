-- Change: dm-ticket-69158-causa-nro-pedido-modif-config | Task: 11.2 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-22
-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158) | Task: 11.2
-- Ajuste del cliente (2026-10-22): N° Pedido alfanumérico. CHK_LOG_MODIF_CONFIGS_PEDIDO pasa de
-- solo dígitos a letras mayúsculas, dígitos y guion. El '-' es especial en SIMILAR TO: va escapado
-- (probado en DESARROLLO: 'AB-12' y '000123' pasan; 'AB 12', 'AB/12', 'ab-12' y 'ÑA1' no).
-- Las mayúsculas las asegura PROC_INS_LOG_MODIF_CONFIG (script 09) con UPPER.
-- Se puede correr antes o después del 09. También sirve en una base donde ya se corrió la versión
-- anterior del consolidado.
-- DESTRUCTIVO (recrea un constraint existente). Respaldo:
--   rollback/20261022-08-09-log-modif-configs-pedido-alfanumerico-rollback.sql.

ALTER TABLE LOG_MODIF_CONFIGS DROP CONSTRAINT CHK_LOG_MODIF_CONFIGS_PEDIDO;

ALTER TABLE LOG_MODIF_CONFIGS ADD CONSTRAINT CHK_LOG_MODIF_CONFIGS_PEDIDO CHECK (NRO_PEDIDO SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\');
