-- Datos de prueba (descartable) - change rg-refacturar-comprobante-correcciones, task 7.1
-- DESARROLLO no tiene comprobantes timbrados (TIMBRADOS_XML_WS vacia) y PROC_REFACTURAR_COMP solo
-- refactura comprobantes con fila en TIMBRADOS_XML_WS. Se agrega un timbrado ficticio a una factura real
-- de DESARROLLO (talonario 1073742650, B-0115-00006247, sin asientos ni cuotas) para probar el caso exitoso.
-- Inverso (si la refacturacion no se llego a ejecutar):
--   DELETE FROM TIMBRADOS_XML_WS WHERE COD_TALONARIO = 1073742650 AND NRO_COMPROBANTE = 'B-0115-00006247';
-- Si se refacturo, el comprobante original queda ANULADO = 1 y en COMPROBANTES_CANCELADOS, y existe la copia
-- nueva: no se revierte con este script.

INSERT INTO TIMBRADOS_XML_WS (COD_TALONARIO, NRO_COMPROBANTE, CANCELADO, UUID, FECHA_TIMBRADO, FECHA_CREACION,
    OBSERVACIONES_JK)
VALUES (1073742650, 'B-0115-00006247', 0, 'PRUEBA-RG-REFACTURAR-0001', '2026-11-25T10:00:00', CURRENT_TIMESTAMP,
    'Timbrado ficticio de prueba - change rg-refacturar-comprobante-correcciones');
