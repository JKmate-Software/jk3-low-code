-- Change: fl-pesificar-cobertura-convenio-entidad | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-03
-- Agrega COD_MONEDA/COTIZACION a SERVICIO_SEPELIO_ENTIDADES, para trazar con que moneda y cotizacion
-- se pesifico cada MONTO_CUBRE (ver design.md, Decision D3). Columnas NULLABLE, sin DEFAULT ni NOT
-- NULL: NULL representa "moneda corriente del sistema" tanto para las filas historicas como para las
-- altas nuevas en esa moneda. Aditivo, no destructivo: no requiere rollback (db-scripts/README.md).

ALTER TABLE SERVICIO_SEPELIO_ENTIDADES ADD COD_MONEDA INTEGER;
ALTER TABLE SERVICIO_SEPELIO_ENTIDADES ADD COTIZACION NUMERIC(18, 3);

ALTER TABLE SERVICIO_SEPELIO_ENTIDADES
  ADD CONSTRAINT FK_SERV_SEP_ENTIDADES_MONEDA FOREIGN KEY (COD_MONEDA) REFERENCES MONEDAS (COD_MONEDA);
