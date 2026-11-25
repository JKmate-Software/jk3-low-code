-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Nivelacion de DESARROLLO con Plenitud: agrega COD_USUARIO_BAJA y FECHA_HORA_BAJA a CONFIG_CUOTA_PER_CLIENTES
-- (mismos dominios que en plenitud-test). PROC_SET_REACTIVACION_MASIVA las limpia al reactivar integrantes.
-- Idempotente: solo agrega las columnas que faltan (en Plenitud no hace nada).
-- Rollback: rollback/01-config-cuota-per-clientes-columnas-baja-rollback.sql

SET TERM ^ ;

EXECUTE BLOCK AS
BEGIN
  IF (NOT EXISTS (SELECT 1 FROM RDB$RELATION_FIELDS
                  WHERE RDB$RELATION_NAME = 'CONFIG_CUOTA_PER_CLIENTES'
                    AND RDB$FIELD_NAME = 'COD_USUARIO_BAJA')) THEN
    EXECUTE STATEMENT 'ALTER TABLE CONFIG_CUOTA_PER_CLIENTES ADD COD_USUARIO_BAJA T_CLAVE_UNICA';

  IF (NOT EXISTS (SELECT 1 FROM RDB$RELATION_FIELDS
                  WHERE RDB$RELATION_NAME = 'CONFIG_CUOTA_PER_CLIENTES'
                    AND RDB$FIELD_NAME = 'FECHA_HORA_BAJA')) THEN
    EXECUTE STATEMENT 'ALTER TABLE CONFIG_CUOTA_PER_CLIENTES ADD FECHA_HORA_BAJA T_FECHA_HORA';
END^

SET TERM ; ^
