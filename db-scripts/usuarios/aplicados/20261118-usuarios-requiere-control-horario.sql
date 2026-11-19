-- Change: gr-usuarios-requiere-control-horario | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-18
-- Change: gr-usuarios-requiere-control-horario | Tarea JKmate #6792
-- Agrega USUARIOS.REQUIERE_CONTROL_HORARIO (T_BOOLEAN_NULL): 1 = requiere control de horario; NULL/0 = no.
-- Idempotente: solo crea la columna si no existe (en AREVALO ya existe: no-op).
-- Inverso (solo en bases donde este script creó la columna):
--   ALTER TABLE USUARIOS DROP REQUIERE_CONTROL_HORARIO;

SET TERM ^ ;

EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS (SELECT 1
                    FROM RDB$RELATION_FIELDS RF
                   WHERE RF.RDB$RELATION_NAME = 'USUARIOS'
                     AND RF.RDB$FIELD_NAME = 'REQUIERE_CONTROL_HORARIO')) THEN
    EXECUTE STATEMENT 'ALTER TABLE USUARIOS ADD REQUIERE_CONTROL_HORARIO T_BOOLEAN_NULL';
END^

SET TERM ; ^
