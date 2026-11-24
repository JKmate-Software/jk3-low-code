-- Change: dm-ticket-69531-pagos-titulares-retirados | Datos de prueba en DESARROLLO (descartables, fuera del flujo de pendientes/)
-- Requiere 01-tipos-vencimientos-reactiva-al-dia.sql aplicado. DESARROLLO tiene ESTREACORI = '23,1014' y ESTREACDES = 1.
-- Casos (los dos en estado 23 "B", sin contrato y sin SUSPENDIDO_HASTA):
--   36885 (cliente 188715): 1 cuota impaga (cuota 41, vence 31/05/2009). Cobrarla -> se reactiva.
--   37546 (cliente 50105): 141 cuotas impagas. Cobrar solo una -> sigue en 23.
-- Estado previo: TIPOS_VENCIMIENTOS 1 sin REACTIVA_AL_DIA; 36885 y 37546 con COD_CONTRATO_SS NULL.
-- Inverso:
--   UPDATE TIPOS_VENCIMIENTOS SET REACTIVA_AL_DIA = 0 WHERE COD_TIPO_VENCIMIENTO = 1;
--   UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_CONTRATO_SS = NULL WHERE COD_CONFIGURACION IN (36885, 37546);
--   (y, si 36885 se reactivo: UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_ESTADO_DEUDA = 23 WHERE COD_CONFIGURACION = 36885;)
-- Prueba 4.5 (agregado 2026-11-19, aplicado por el agente): REACTIVA_AL_DIA = 0 en el vencimiento 1 y la solicitud 2687
-- (cliente 58353, documento 264722, estado 23, una sola cuota impaga: la 38) al contrato 1. Estado previo de 2687: COD_CONTRATO_SS NULL.
--   Inverso: UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_CONTRATO_SS = NULL WHERE COD_CONFIGURACION = 2687;

UPDATE TIPOS_VENCIMIENTOS SET REACTIVA_AL_DIA = 1 WHERE COD_TIPO_VENCIMIENTO = 1;

-- Contrato 1 = tipo de vencimiento 1 ("prueba 1")
UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_CONTRATO_SS = 1 WHERE COD_CONFIGURACION IN (36885, 37546);

-- Prueba 4.5
-- UPDATE TIPOS_VENCIMIENTOS SET REACTIVA_AL_DIA = 0 WHERE COD_TIPO_VENCIMIENTO = 1;
-- UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_CONTRATO_SS = 1 WHERE COD_CONFIGURACION = 2687;
