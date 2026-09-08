-- Change: openspec/changes/fix-descuento-cobertura-articulos-facturar
-- Agrega la columna DESCUENTO a CALL_CENTER_COBERTURAS, que no la tiene hoy
-- (a diferencia de SERVICIO_SEPELIO_ENTIDADES.DESCUENTO, que ya existe).
-- Debe aplicarse ANTES que los scripts que la referencian:
--   registrar-descuento-configurado-ins-cob-llamada-compl.sql (llamada_cob_paq)
--   propagar-descuento-conversion-llamada-a-servicio-sep.sql (llamada_cob_paq)

ALTER TABLE CALL_CENTER_COBERTURAS ADD DESCUENTO T_MONEDA;
