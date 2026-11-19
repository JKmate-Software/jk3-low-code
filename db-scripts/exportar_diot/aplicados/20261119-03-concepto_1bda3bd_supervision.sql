-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Task: 2.3 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-19
-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Tarea 6831 | Ticket 73822
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador
--   (design.md D1). No se aplica en DESARROLLO.
-- Que hace: pasa el renglon de 0-0000-1BDA3BD (COD_COMPROBANTE_PROVEEDOR 10187, proveedor 10436,
--   "Supervision Jardin Jordan Febrero") del concepto CPRO-0004 (construccion, cuenta 4243) a CPRO-0009
--   (supervision, cuenta 4244), como lo imputa la planilla (design.md D7). Pedido del desarrollador el
--   2026-11-19.
--   El asiento (582068) ya debita la cuenta 4244: no cambia. NETO, IVA, alicuota y total no cambian (los dos
--   conceptos van al 16%).
-- Destructivo (UPDATE de datos existentes). Respaldo:
--   rollback/tepic-prod-03-concepto_1bda3bd_supervision-rollback.sql
-- Idempotente: con la guarda de articulo origen, una segunda corrida afecta 0 filas.

UPDATE DET_COMPROBANTES_PROVEEDORES SET COD_ARTICULO = 'CPRO-0009', DETALLE = 'SUPERVISION DE OBRAS CRIPTAS'
WHERE COD_COMPROBANTE_PROVEEDOR = 10187 AND ORDEN = 1 AND COD_ARTICULO = 'CPRO-0004';
