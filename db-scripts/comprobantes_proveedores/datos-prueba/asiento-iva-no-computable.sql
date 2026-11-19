-- Change: apt-asiento-prov-iva-no-computable | Task 3.1 | Solo DESARROLLO, descartable.
-- Las facturas no deducibles se asientan con el modelo 71 (el mismo de las deducibles: CP_DARTNET +
--   CP_DETIMPU al Debe, CP_TOTAL a la 3964 al Haber); la marca IVA_NO_COMPUTABLE del tipo es lo que cambia
--   el resultado. En DESARROLLO el tipo 10731 ya usa el modelo 71: solo se marca el tipo.
--   (En tepic-prod el modelo 88 se borra y los tipos no deducibles pasan al 71; ver design.md.)
-- Inverso al final del archivo.

UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 1 WHERE COD_TIPO_COMPROBANTE = 10731;

-- Inverso:
-- UPDATE TIPOS_COMPROBANTES SET IVA_NO_COMPUTABLE = 0 WHERE COD_TIPO_COMPROBANTE = 10731;
