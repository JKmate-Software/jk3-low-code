-- Segunda vez que se corrompe el mismo dato: la version anterior de manuales.spec.js todavia
-- usaba el modulo real "Configuracion Inicial" (COD_MODULO=12) de "Funeraria" para el caso de
-- "modulo ya vinculado" y quedo a mitad de camino (fallo el paso de restauracion via UI) antes
-- de reescribir el spec para usar el manual de prueba (COD_MANUAL=2) en vez del real. El spec ya
-- no toca mas COD_MODULO=12 de aca en adelante.

UPDATE MANUALES_MODULOS SET ORDEN = 1 WHERE COD_MANUAL = 1 AND COD_MODULO = 12;
DELETE FROM MANUALES_MODULOS WHERE COD_MANUAL = 1 AND COD_MODULO = 8;
