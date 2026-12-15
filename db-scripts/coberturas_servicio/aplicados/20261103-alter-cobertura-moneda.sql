-- Change: fl-pesificar-cobertura-convenio-entidad | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-03
-- Agrega COD_MONEDA a COBERTURA. Columna NULLABLE, sin DEFAULT ni NOT NULL: NULL representa "moneda
-- corriente del sistema" tanto para las coberturas historicas como para las nuevas en esa moneda
-- (ver design.md, Decision D1). Aditivo, no destructivo: no requiere rollback (db-scripts/README.md).

ALTER TABLE COBERTURA ADD COD_MONEDA INTEGER;

ALTER TABLE COBERTURA
  ADD CONSTRAINT FK_COBERTURA_MONEDA FOREIGN KEY (COD_MONEDA) REFERENCES MONEDAS (COD_MONEDA);
