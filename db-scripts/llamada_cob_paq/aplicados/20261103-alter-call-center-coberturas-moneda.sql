-- Change: fl-pesificar-cobertura-convenio-entidad | Task: 3.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-03
-- Agrega COD_MONEDA/COTIZACION a CALL_CENTER_COBERTURAS, para trazar con que moneda y cotizacion se
-- pesifico cada MONTO_CUBRE (ver design.md, Decision D3). Columnas NULLABLE, sin DEFAULT ni NOT NULL:
-- NULL representa "moneda corriente del sistema" tanto para las filas historicas como para las altas
-- nuevas en esa moneda. Aditivo, no destructivo: no requiere rollback (db-scripts/README.md).

ALTER TABLE CALL_CENTER_COBERTURAS ADD COD_MONEDA INTEGER;
ALTER TABLE CALL_CENTER_COBERTURAS ADD COTIZACION NUMERIC(18, 3);

ALTER TABLE CALL_CENTER_COBERTURAS
  ADD CONSTRAINT FK_CALL_CENTER_COBERTURAS_MON FOREIGN KEY (COD_MONEDA) REFERENCES MONEDAS (COD_MONEDA);
