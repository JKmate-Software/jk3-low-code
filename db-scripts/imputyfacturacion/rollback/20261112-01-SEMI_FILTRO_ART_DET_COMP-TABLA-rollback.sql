-- Rollback de 01-SEMI_FILTRO_ART_DET_COMP-TABLA.sql (change ap-tarea-6768-nc-descuento-prorrateo-conceptos)
-- Antes del change la columna no existia en DESARROLLO (verificado con RDB$RELATION_FIELDS el 2026-11-11).
-- Aplicar solo despues de revertir 07 y 10 (que la usan).

ALTER TABLE SEMI_FILTRO_ART_DET_COMP DROP TABLA;
