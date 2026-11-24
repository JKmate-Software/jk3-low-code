-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Rollback de 01-config-cuota-per-clientes-columnas-baja.sql
-- Estado previo en DESARROLLO (verificado el 2026-11-13, task 1.1: SELECT sobre RDB$RELATION_FIELDS de
-- CONFIG_CUOTA_PER_CLIENTES con COD_USUARIO_BAJA / FECHA_HORA_BAJA devolvio 0 filas): la tabla NO tiene
-- COD_USUARIO_BAJA ni FECHA_HORA_BAJA. Revertir = quitarlas. Solo para DESARROLLO: en Plenitud las columnas ya existian antes del change
-- y NO deben borrarse.
-- Requiere antes quitar PROC_SET_REACTIVACION_MASIVA (las referencia).

ALTER TABLE CONFIG_CUOTA_PER_CLIENTES DROP COD_USUARIO_BAJA;

ALTER TABLE CONFIG_CUOTA_PER_CLIENTES DROP FECHA_HORA_BAJA;
