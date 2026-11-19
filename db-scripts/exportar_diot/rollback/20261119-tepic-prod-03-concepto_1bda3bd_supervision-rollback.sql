-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Tarea 6831 | Ticket 73822
-- Respaldo de pendientes/03-concepto_1bda3bd_supervision.sql. Estado de tepic-prod relevado el 2026-11-19:
--   COD_COMPROBANTE_PROVEEDOR 10187, ORDEN 1: COD_ARTICULO 'CPRO-0004', DETALLE 'CONSTRUCCIÓN DE CRIPTAS 4 GAVETAS'.
-- Base: tepic-prod (firebird-clientes). Idempotente.

UPDATE DET_COMPROBANTES_PROVEEDORES SET COD_ARTICULO = 'CPRO-0004', DETALLE = 'CONSTRUCCIÓN DE CRIPTAS 4 GAVETAS'
WHERE COD_COMPROBANTE_PROVEEDOR = 10187 AND ORDEN = 1 AND COD_ARTICULO = 'CPRO-0009';
