-- Change: flcd-fix-hito-asignacion-ticket-portal | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-22
-- Columna nueva, aditiva y nullable: no afecta filas existentes ni a ninguna de las ~90 procedures
-- que ya leen/escriben DET_RECLAMOS_CLIENTES (todas declaran su propia lista de columnas, ninguna
-- hace SELECT * contra la tabla).
-- Para revertir (sin rollback aparte: es un CREATE/adición nueva, ver db-scripts/README.md):
--   ALTER TABLE DET_RECLAMOS_CLIENTES DROP TIPO_HITO;

ALTER TABLE DET_RECLAMOS_CLIENTES ADD TIPO_HITO VARCHAR(30);
