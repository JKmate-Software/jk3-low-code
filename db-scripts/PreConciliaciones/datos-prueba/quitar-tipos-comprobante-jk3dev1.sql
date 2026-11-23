-- Datos de prueba (descartables) | Change: dreg-preconciliacion-entendible | Base: DESARROLLO
-- Quita los tipos de comprobante que dio alta-tipos-comprobante-jk3dev1.sql a JK3DEV1 (1073742472).

DELETE FROM TIPOCOMPROB_USUARIOSAUTORIZADOS A WHERE A.COD_USUARIO = 1073742472;
