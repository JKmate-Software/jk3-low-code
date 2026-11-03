-- Change: dm-ticket-69158-causa-nro-pedido-modif-config | Task: 9.2 | Server: manual | Aplicado: 2026-10-20
-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158) | Task: 9.2
-- Cambio pedido por el cliente (2026-10-20): la Causa de la modificación pasa de texto libre a una
-- categoría de CAT_MENSAJE. Paso 1 de 2 sobre LOG_MODIF_CONFIGS (el paso 2, quitar CAUSA, es el
-- script 07, después de alterar los SPs 05 y 06 que hoy usan esa columna).
-- DESTRUCTIVO: borra todas las filas del log (en DESARROLLO, 6 filas de prueba con Causa en texto
-- libre). Supone que la tabla no tiene datos reales; antes de correrlo en Plenitud, confirmar que
-- allá está vacía o no existe. Respaldo: rollback/20261020-04-07-log-modif-configs-cat-mensaje-rollback.sql.
-- El COMMIT después del DELETE es necesario: la columna NOT NULL sin default solo se puede agregar
-- con la tabla vacía.

DELETE FROM LOG_MODIF_CONFIGS;

COMMIT;

ALTER TABLE LOG_MODIF_CONFIGS ADD COD_CATEGORIA_MENSAJE INTEGER NOT NULL;

ALTER TABLE LOG_MODIF_CONFIGS ADD CONSTRAINT FK_LOG_MODIF_CONFIGS_CAT_MSJ
    FOREIGN KEY (COD_CATEGORIA_MENSAJE) REFERENCES CAT_MENSAJE (COD_CATEGORIA_MENSAJE);
