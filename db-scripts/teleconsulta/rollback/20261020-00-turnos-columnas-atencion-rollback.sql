-- Rollback de pendientes/00-turnos-columnas-atencion.sql (change rg-caps-iniciar-atencion-teleconsulta)
-- Estado previo en DESARROLLO (FUTURO64NUEVO.FDB): TURNOS NO tenia las columnas CONSULTA_INICIADA ni
--   FECHA_INGRESO_SALA_CLIENTE (verificado con RDB$RELATION_FIELDS el 2026-10-19). El script solo
--   agrega columnas nulas; no modifica columnas, datos ni dependencias existentes.
-- Requiere antes: DROP PROCEDURE PROC_INICIAR_ATENCION_TURNO (depende de ambas columnas).

ALTER TABLE TURNOS DROP CONSULTA_INICIADA;
ALTER TABLE TURNOS DROP FECHA_INGRESO_SALA_CLIENTE;
