-- Change: fl-pesificar-articulos-sepelio-uf | Task: 3.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-28
-- Agrega COD_MONEDA/COTIZACION a CALL_CENTER_LLAMADAS_ARTICULOS. Columnas NULLABLE, sin DEFAULT ni
-- NOT NULL: NULL representa "moneda corriente del sistema" tanto para las filas historicas como
-- para las altas nuevas en esa moneda (ver design.md, Decision 2). Aditivo, no destructivo: no
-- requiere rollback (db-scripts/README.md).

ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS ADD COD_MONEDA INTEGER;
ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS ADD COTIZACION NUMERIC(18, 3);

ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS
  ADD CONSTRAINT FK_CALL_LLAM_ART_MONEDA FOREIGN KEY (COD_MONEDA) REFERENCES MONEDAS (COD_MONEDA);
