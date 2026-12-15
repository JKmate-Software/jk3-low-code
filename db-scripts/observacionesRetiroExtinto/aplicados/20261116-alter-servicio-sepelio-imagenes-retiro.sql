-- Change: fl-control-retiro-obito | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-16
-- Agrega a SERVICIO_SEPELIO las columnas necesarias para persistir el resultado del lienzo de
-- marcado del cuerpo, la firma digital y la aclaracion del familiar responsable, capturados en el
-- formulario observacionesRetiroExtinto (codProceso 1125813958).
-- Cambio destructivo sobre un objeto existente (ALTER de SERVICIO_SEPELIO): antes de aplicar,
-- extraer el DDL actual de SERVICIO_SEPELIO con firebird-desarrollo/isql y confirmar el rollback en
-- db-scripts/observacionesRetiroExtinto/rollback/alter-servicio-sepelio-imagenes-retiro-rollback.sql
-- (ese rollback ya es el DROP de las 3 columnas que este script agrega, porque el estado previo es
-- simplemente su ausencia).

ALTER TABLE SERVICIO_SEPELIO ADD IMAGEN_MARCAS_CUERPO BLOB SUB_TYPE 0;
ALTER TABLE SERVICIO_SEPELIO ADD IMAGEN_FIRMA_RETIRA BLOB SUB_TYPE 0;
ALTER TABLE SERVICIO_SEPELIO ADD ACLARACION_RETIRA VARCHAR(100);
