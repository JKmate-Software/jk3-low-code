-- Rollback de: db-scripts/observacionesRetiroExtinto/pendientes/alter-servicio-sepelio-imagenes-retiro.sql
-- Change: fl-control-retiro-obito
-- Estado previo: estas 3 columnas no existian en SERVICIO_SEPELIO (ALTER aditivo, sin filas
-- afectadas) - el rollback es su DROP directo, no hace falta restaurar datos.
-- Revisar antes de ejecutar: si ya se cargaron registros usando estas columnas, al dropearlas se
-- pierde esa informacion.

ALTER TABLE SERVICIO_SEPELIO DROP ACLARACION_RETIRA;
ALTER TABLE SERVICIO_SEPELIO DROP IMAGEN_FIRMA_RETIRA;
ALTER TABLE SERVICIO_SEPELIO DROP IMAGEN_MARCAS_CUERPO;
