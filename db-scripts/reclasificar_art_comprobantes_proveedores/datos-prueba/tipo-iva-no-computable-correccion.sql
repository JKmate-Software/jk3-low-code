-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Task: 3.4 / 4.5 / 5.4 / 7.3 | Base: desarrollo (solo)
-- Datos de prueba descartables: DESARROLLO no tiene tipos con IVA_NO_COMPUTABLE = 1. Marca temporalmente
-- "Facturas Cajas Chicas" (10696, valor previo 0), igual que la tarea 6935, para probar la corrección y la
-- regresión del cambio de artículo en un tipo no computable. Avisar antes de correrlo: afecta a todos los
-- comprobantes del tipo en DESARROLLO mientras dure la prueba.
-- Verificar antes: SELECT IVA_NO_COMPUTABLE FROM TIPOS_COMPROBANTES WHERE COD_TIPO_COMPROBANTE = 10696;  -> 0

-- 1. Marcar (task 3.4)
UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 1 WHERE COD_TIPO_COMPROBANTE = 10696;

-- 2. Revertir al terminar las pruebas (task 7.3)
-- UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 0 WHERE COD_TIPO_COMPROBANTE = 10696;
