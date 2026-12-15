-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/amo-ver-comp-prov-nro-documento-soporte
-- Limpieza: UPDATE COMPROBANTES_PROVEEDORES SET NRO_DOCUMENTO_SOPORTE = NULL
--             WHERE COD_COMPROBANTE_PROVEEDOR = 129248 AND NRO_DOCUMENTO_SOPORTE = 990001;
-- Idempotente: reejecutable (solo toca la fila si sigue sin dato).
--
-- En DESARROLLO ningún comprobante tiene NRO_DOCUMENTO_SOPORTE cargado (0 de 92.390 al 2026-11-03).
-- Carga un valor en el comprobante 129248 y deja sin dato el 129247: mismo proveedor
-- (COD_PROVEEDOR 1073741850), misma fecha (28/09/2026) y mismo tipo (1073741876). Filtrando por ese
-- proveedor y esa fecha en GRILLA_COMP_PROV se ven los dos casos juntos. El usuario de prueba tiene
-- que tener autorizado el tipo de comprobante 1073741876 (TIPOCOMPROB_USUARIOSAUTORIZADOS).
-- COMPROBANTES_PROVEEDORES solo tiene triggers BEFORE INSERT: este UPDATE no dispara lógica.

UPDATE COMPROBANTES_PROVEEDORES
   SET NRO_DOCUMENTO_SOPORTE = 990001
 WHERE COD_COMPROBANTE_PROVEEDOR = 129248
   AND NRO_DOCUMENTO_SOPORTE IS NULL;
