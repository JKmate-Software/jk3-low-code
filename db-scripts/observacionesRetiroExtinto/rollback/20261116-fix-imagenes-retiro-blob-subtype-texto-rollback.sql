-- Rollback de: aplicados/20261116-fix-imagenes-retiro-blob-subtype-texto.sql
-- Change: fl-control-retiro-obito
-- Vuelve IMAGEN_MARCAS_CUERPO/IMAGEN_FIRMA_RETIRA a BLOB SUB_TYPE 0 (el estado anterior a esta
-- correccion). NO RECOMENDADO: ese era justamente el estado que causaba el error de casteo
-- "Unable to cast object of type 'System.String' to type 'System.Byte[]'" al guardar/leer desde el
-- formulario. Solo usar si hay que revertir por algun otro motivo, perdiendo los datos ya guardados
-- en esas 2 columnas (el DROP las vacia).

ALTER TABLE SERVICIO_SEPELIO DROP IMAGEN_MARCAS_CUERPO;
ALTER TABLE SERVICIO_SEPELIO DROP IMAGEN_FIRMA_RETIRA;
ALTER TABLE SERVICIO_SEPELIO ADD IMAGEN_MARCAS_CUERPO BLOB SUB_TYPE 0;
ALTER TABLE SERVICIO_SEPELIO ADD IMAGEN_FIRMA_RETIRA BLOB SUB_TYPE 0;
