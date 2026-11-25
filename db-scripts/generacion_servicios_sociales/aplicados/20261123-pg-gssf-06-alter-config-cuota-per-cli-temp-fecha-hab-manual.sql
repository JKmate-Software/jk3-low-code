-- Change: pg-gen-serv-soc-futuro-ajustes | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-23
-- Change OpenSpec: pg-gen-serv-soc-futuro-ajustes (tarea JKmate #6878) | Task: 2.1
-- Marca de fecha de habilitación cargada a mano por el usuario en Generación de Servicios Sociales
-- (111161007). 1 = PROC_GUARDAR_TMP_CONF_TEMP no recalcula FECHA_HABILITACION de la fila.
-- Las filas existentes quedan en 0 (Firebird 3 completa con el DEFAULT al agregar NOT NULL).
-- Objeto nuevo (columna). Inverso:
--   ALTER TABLE CONFIG_CUOTA_PER_CLI_TEMP DROP FECHA_HAB_MANUAL;

ALTER TABLE CONFIG_CUOTA_PER_CLI_TEMP ADD FECHA_HAB_MANUAL SMALLINT DEFAULT 0 NOT NULL CHECK (FECHA_HAB_MANUAL IN (0, 1));
