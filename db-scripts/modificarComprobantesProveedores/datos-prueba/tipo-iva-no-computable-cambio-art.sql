-- Change: apt-tarea-6935-iva-no-computable-cambio-art | Task: 3.1 / 3.5 | Base: desarrollo (solo)
-- Datos de prueba descartables: DESARROLLO no tiene tipos con IVA_NO_COMPUTABLE = 1. Marca
-- temporalmente "Facturas Cajas Chicas" (10696, valor previo 0) para probar el cambio de artículo
-- en un contabilizado de ese tipo. Avisar antes de correrlo: afecta a todos los comprobantes del
-- tipo en DESARROLLO mientras dure la prueba.
-- Verificar antes: SELECT IVA_NO_COMPUTABLE FROM TIPOS_COMPROBANTES WHERE COD_TIPO_COMPROBANTE = 10696;  -> 0

-- 1. Marcar (task 3.1)
UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 1 WHERE COD_TIPO_COMPROBANTE = 10696;

-- 2. Revertir al terminar las pruebas (task 3.5)
-- UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 0 WHERE COD_TIPO_COMPROBANTE = 10696;
