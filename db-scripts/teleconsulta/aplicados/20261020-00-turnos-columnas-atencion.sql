-- Change: rg-caps-iniciar-atencion-teleconsulta | Task: 1.1 | Server: manual | Aplicado: 2026-10-20
-- Change: rg-caps-iniciar-atencion-teleconsulta | Task: 1.1
-- Base destino: DESARROLLO (FUTURO64NUEVO.FDB). Alinea TURNOS con la base de CAPS, donde las dos
--   columnas ya existen (CONSULTA_INICIADA SMALLINT, FECHA_INGRESO_SALA_CLIENTE TIMESTAMP).
-- Cambio sobre tabla existente (solo agrega columnas nulas): respaldo/inverso en
--   rollback/00-turnos-columnas-atencion-rollback.sql.
-- Idempotente: cada columna se agrega solo si no existe.

SET TERM ^ ;

EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS (SELECT 1 FROM RDB$RELATION_FIELDS
                  WHERE RDB$RELATION_NAME = 'TURNOS' AND RDB$FIELD_NAME = 'CONSULTA_INICIADA')) THEN
    EXECUTE STATEMENT 'ALTER TABLE TURNOS ADD CONSULTA_INICIADA SMALLINT';

  IF (NOT EXISTS (SELECT 1 FROM RDB$RELATION_FIELDS
                  WHERE RDB$RELATION_NAME = 'TURNOS' AND RDB$FIELD_NAME = 'FECHA_INGRESO_SALA_CLIENTE')) THEN
    EXECUTE STATEMENT 'ALTER TABLE TURNOS ADD FECHA_INGRESO_SALA_CLIENTE TIMESTAMP';
END^

SET TERM ; ^
