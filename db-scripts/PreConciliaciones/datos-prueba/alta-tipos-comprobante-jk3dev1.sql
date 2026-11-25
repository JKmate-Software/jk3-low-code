-- Datos de prueba (descartables) | Change: dreg-preconciliacion-entendible | Base: DESARROLLO
-- Autoriza al usuario de desarrollo JK3DEV1 (1073742472) los mismos tipos de comprobante que tiene el
-- usuario 44: sin ellos "Traer datos" de Pre Conciliación no trae movimientos del sistema
-- (PROC_CONCILIACIONES_NUEVA filtra por TIPOS_COMP_USUARIOS_ASIG). Solo agrega filas; no toca las del 44.
-- Se borra con datos-prueba/quitar-tipos-comprobante-jk3dev1.sql.

INSERT INTO TIPOCOMPROB_USUARIOSAUTORIZADOS (COD_TIPO_COMPROBANTE, COD_USUARIO)
SELECT A.COD_TIPO_COMPROBANTE, 1073742472
FROM TIPOCOMPROB_USUARIOSAUTORIZADOS A
WHERE A.COD_USUARIO = 44
  AND NOT EXISTS (SELECT 1 FROM TIPOCOMPROB_USUARIOSAUTORIZADOS X
    WHERE X.COD_TIPO_COMPROBANTE = A.COD_TIPO_COMPROBANTE AND X.COD_USUARIO = 1073742472);
