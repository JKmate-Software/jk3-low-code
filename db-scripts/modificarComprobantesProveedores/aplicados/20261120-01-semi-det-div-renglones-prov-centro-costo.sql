-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica SEMI_DET_DIV_RENGLONES_PROV: agrega el centro de costo elegido para cada destino de la
-- división o del cambio de artículo (NULL = el del renglón original). Ver design.md Decisión 2.
-- Respaldo / inverso: rollback/01-semi-det-div-renglones-prov-centro-costo-rollback.sql
--   (aplicarlo después de restaurar los SPs 04 a 12, que usan la columna)

ALTER TABLE SEMI_DET_DIV_RENGLONES_PROV ADD COD_CENTRO_COSTO T_CLAVE_UNICA;

ALTER TABLE SEMI_DET_DIV_RENGLONES_PROV
  ADD CONSTRAINT FK_SEMI_DET_DIV_RENG_PROV_CC FOREIGN KEY (COD_CENTRO_COSTO)
  REFERENCES CENTROS_COSTOS (COD_CENTRO_COSTO);
