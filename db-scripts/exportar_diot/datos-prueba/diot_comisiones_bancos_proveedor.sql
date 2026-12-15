-- Change: ap-diot-iva-comisiones-bancarias | Tarea 6690 | Ticket 73822
-- DATOS DE PRUEBA - solo base local tepic (E:\Bases\JARDINESTEPIC20261013.fdb). Nunca en tepic-prod ni tepic-test.
-- Simula la configuracion que va a cargar Tepic: proveedor en los bancos (ENTIDADES.COD_PROVEEDOR) y banco en la
-- cuenta 14523 BANORTE INVERSION. En la copia local solo existe el proveedor de bancos 11274 (BANCO SANTANDER
-- MEXICO); Banorte (13673) y BBVA (13674) existen solo en prod, asi que aca los tres bancos apuntan a 11274.
--
-- Inverso (estado previo verificado el 2026-11-12: los tres COD_PROVEEDOR y el COD_BANCO de la 14523 en NULL):
--   UPDATE ENTIDADES SET COD_PROVEEDOR = NULL WHERE COD_ENTIDAD IN (1101231, 1101232, 5005539);
--   UPDATE CUENTAS_FONDOS SET TIPO_CUENTA = 'Otras', COD_BANCO = NULL WHERE COD_CUENTA = 14523;
-- La 14523 era TIPO_CUENTA 'Otras' y CK_CUENTAS_FONDOS1 solo admite COD_BANCO en cuentas 'Bancos': se cambia
-- el tipo junto con el banco, igual que ya esta en tepic-prod (verificado 2026-11-13: 'Bancos', COD_BANCO 5005539).

UPDATE ENTIDADES SET COD_PROVEEDOR = 11274 WHERE COD_ENTIDAD IN (1101231, 1101232, 5005539);
UPDATE CUENTAS_FONDOS SET TIPO_CUENTA = 'Bancos', COD_BANCO = 5005539 WHERE COD_CUENTA = 14523;
