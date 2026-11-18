-- Change: apt-asiento-prov-iva-no-computable | Task 2.1
-- Agrega ARTICULOS_REGLAS_CONDICIONALES.ORDEN solo si falta (idempotente). PROC_GET_CUENTA_X_COND_REG_PROV
--   ordena las reglas por artículo por esta columna. En DESARROLLO, tepic y Honduras ya existe (no-op);
--   falta en la copia local de Plenitud.
-- No-op en DESARROLLO => la auditoría de DDL no lo registra: al archivar, sumar este bloque a la migración.
-- Inverso (solo si la agregó): ALTER TABLE ARTICULOS_REGLAS_CONDICIONALES DROP ORDEN;

SET TERM ^ ;

EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS (SELECT 1 FROM RDB$RELATION_FIELDS
                  WHERE RDB$RELATION_NAME = 'ARTICULOS_REGLAS_CONDICIONALES'
                    AND RDB$FIELD_NAME = 'ORDEN')) THEN
    EXECUTE STATEMENT 'ALTER TABLE ARTICULOS_REGLAS_CONDICIONALES ADD ORDEN INTEGER';
END^

SET TERM ; ^
