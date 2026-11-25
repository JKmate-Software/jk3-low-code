-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Task: 2.2 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-19
-- Change: apt-tarea-6831-correccion-comprobantes-construccion | Tarea 6831 | Ticket 73822
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador
--   (design.md D1). No se aplica en DESARROLLO.
-- Que hace: pasa al tipo 10941 'FCON' "Factura Construccion" los 110 comprobantes de la planilla
--   workspace/Correcion Construccion.xlsx que todavia no lo tienen (design.md D3): 11 de 10432
--   "Factura Compras" y 99 de 10700 "Factura Gastos". Los codigos salen del cruce numero + proveedor
--   (proveedores 10352, 10436, 10155, 11422, 10712 y 13615); los otros 8 de la planilla ya son 10941.
--   No toca detalle, alicuotas ni asiento (eso lo hace la corrida de otras-bases/, task 3).
-- Destructivo (UPDATE de datos existentes). Respaldo:
--   rollback/tepic-prod-02-tipo_comprobante_construccion_excel-rollback.sql
-- Idempotente: con la guarda de tipo origen, una segunda corrida afecta 0 filas.
-- Esperado: 11 filas en el primer UPDATE y 99 en el segundo.

UPDATE COMPROBANTES_PROVEEDORES SET COD_TIPO_COMPROBANTE = 10941
WHERE COD_TIPO_COMPROBANTE = 10432
AND COD_COMPROBANTE_PROVEEDOR IN (
  11943, 11946, 17359, 20291, 10960, 17317, 20624, 17362, 20273, 20275, 20403);

UPDATE COMPROBANTES_PROVEEDORES SET COD_TIPO_COMPROBANTE = 10941
WHERE COD_TIPO_COMPROBANTE = 10700
AND COD_COMPROBANTE_PROVEEDOR IN (
  6614, 6615, 6621, 6924, 7239, 7240, 7887, 7891, 8695, 8705, 8706, 8973, 8974, 9320, 9321, 9752,
  9753, 10176, 10177, 10187, 10397, 10399, 10697, 10698, 11062, 11755, 11756, 11884, 11885, 12212,
  12213, 12483, 12486, 12835, 12836, 13097, 13100, 13548, 13549, 13826, 13827, 14358, 14359, 14360,
  14361, 14852, 14853, 15580, 15581, 15851, 15856, 16257, 16258, 16596, 16597, 16813, 16816, 16819,
  17281, 17282, 17658, 17659, 17983, 17984, 18053, 18055, 18496, 18497, 18823, 18824, 19425, 19426,
  19430, 19702, 19703, 19958, 19959, 20331, 20332, 22546, 23015, 23016, 10395, 11061, 11881, 11882,
  13103, 13109, 14857, 14858, 16606, 16608, 17909, 17910, 19723, 22540, 22577, 22836, 16936);
