-- Revierte corregir-cod-cliente-reclamos-unidos-sa.sql usando el respaldo BK20261027_RECLAMOS_COD_CLIENTE.
-- No usa una condicion por COD_CLIENTE/COD_USUARIO porque ya existia 1 ticket legitimo
-- con COD_CLIENTE=502055 para estos mismos usuarios antes del fix; revertir por condicion
-- lo arrastraria de vuelta a 501829 por error.

UPDATE RECLAMOS
SET COD_CLIENTE = (
    SELECT bk.COD_CLIENTE_ORIGINAL
    FROM BK20261027_RECLAMOS_COD_CLIENTE bk
    WHERE bk.COD_RECLAMO = RECLAMOS.COD_RECLAMO
)
WHERE COD_RECLAMO IN (SELECT COD_RECLAMO FROM BK20261027_RECLAMOS_COD_CLIENTE);

DROP TABLE BK20261027_RECLAMOS_COD_CLIENTE;
