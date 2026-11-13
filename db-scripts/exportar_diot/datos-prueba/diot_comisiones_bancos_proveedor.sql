-- Change: ap-diot-iva-comisiones-bancarias | Tarea 6690 | Ticket 73822
-- DATOS DE PRUEBA - solo base local tepic (E:\Bases\JARDINESTEPIC20261013.fdb). Nunca en tepic-prod ni tepic-test.
-- Simula la configuracion que va a cargar Tepic: proveedor en los bancos (ENTIDADES.COD_PROVEEDOR) y banco en la
-- cuenta 14523 BANORTE INVERSION. En la copia local solo existe el proveedor de bancos 11274 (BANCO SANTANDER
-- MEXICO); Banorte (13673) y BBVA (13674) existen solo en prod, asi que aca los tres bancos apuntan a 11274.
--
-- Inverso (estado previo verificado el 2026-11-12: los tres COD_PROVEEDOR y el COD_BANCO de la 14523 en NULL):
--   UPDATE ENTIDADES SET COD_PROVEEDOR = NULL WHERE COD_ENTIDAD IN (1101231, 1101232, 5005539);
--   UPDATE CUENTAS_FONDOS SET COD_BANCO = NULL WHERE COD_CUENTA = 14523;

UPDATE ENTIDADES SET COD_PROVEEDOR = 11274 WHERE COD_ENTIDAD IN (1101231, 1101232, 5005539);
UPDATE CUENTAS_FONDOS SET COD_BANCO = 5005539 WHERE COD_CUENTA = 14523;
