-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/rg-tarea-6813-talonario-nif-bien-uso (task 3.1)
-- Limpieza: correr el UPDATE comentado al final (E.S001 no tenia talonarios de baja el 2026-11-16;
--           ningun bien de DESARROLLO los tenia). Idempotente: reejecutable.
-- Carga talonarios de baja distintos (normal y NIF) en un bien real, porque DESARROLLO no tiene ninguno,
-- para verificar que PROC_GET_BIEN_USO devuelve cada descripcion y que modificar el bien desde
-- abm/articulos ya no los pone en NULL.
--   1073742319 = ACREDITACION COBROS BANCARD (normal)
--   1073742318 = ACREDITACION PAGO EXPRESS   (NIF)

UPDATE BIENES_USO
SET COD_TALONARIO_BAJA_AMOR = 1073742319,
    COD_TALONARIO_BAJA_AMOR_NIF = 1073742318
WHERE COD_BIEN_USO = 'E.S001';

-- Limpieza:
-- UPDATE BIENES_USO SET COD_TALONARIO_BAJA_AMOR = NULL, COD_TALONARIO_BAJA_AMOR_NIF = NULL WHERE COD_BIEN_USO = 'E.S001';
