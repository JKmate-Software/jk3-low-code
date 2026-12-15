-- Change: rg-observaciones-reversion-fondos | Task: 1.2 | Server: manual | Aplicado: 2026-10-16
-- Change OpenSpec: rg-observaciones-reversion-fondos (Tarea JKmate #6355, Ticket #72579)
--
-- Agrega la columna OBSERVACIONES (dominio T_TEXTO) a MOVIMIENTOS_FONDOS y a
-- SEMI_MOVIMIENTOS_FONDOS solo si no existe. Idempotente: en DESARROLLO ambas columnas ya
-- existen y el bloque no hace nada. Pensado para la base de Tepic, donde no se confirmó.
-- Debe correrse ANTES de 02_proc_set_revertir_mov_fondo_jk3.sql.

SET TERM ^ ;

EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS(SELECT 1 FROM RDB$RELATION_FIELDS RF
                 WHERE RF.RDB$RELATION_NAME = 'MOVIMIENTOS_FONDOS'
                   AND RF.RDB$FIELD_NAME = 'OBSERVACIONES')) THEN
    EXECUTE STATEMENT 'ALTER TABLE MOVIMIENTOS_FONDOS ADD OBSERVACIONES T_TEXTO';

  IF (NOT EXISTS(SELECT 1 FROM RDB$RELATION_FIELDS RF
                 WHERE RF.RDB$RELATION_NAME = 'SEMI_MOVIMIENTOS_FONDOS'
                   AND RF.RDB$FIELD_NAME = 'OBSERVACIONES')) THEN
    EXECUTE STATEMENT 'ALTER TABLE SEMI_MOVIMIENTOS_FONDOS ADD OBSERVACIONES T_TEXTO';
END^

SET TERM ; ^
