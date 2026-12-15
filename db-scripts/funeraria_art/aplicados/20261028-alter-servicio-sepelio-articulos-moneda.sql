-- Change: fl-pesificar-articulos-sepelio-uf | Task: 3.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-28
-- Agrega COD_MONEDA/COTIZACION a SERVICIO_SEPELIO_ARTICULOS. Mismo criterio que
-- 01-alter-call-center-llamadas-articulos-moneda.sql (llamada_art): columnas NULLABLE, sin DEFAULT
-- ni NOT NULL. Aditivo, no destructivo: no requiere rollback.

ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COD_MONEDA INTEGER;
ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COTIZACION NUMERIC(18, 3);

ALTER TABLE SERVICIO_SEPELIO_ARTICULOS
  ADD CONSTRAINT FK_SERV_SEP_ART_MONEDA FOREIGN KEY (COD_MONEDA) REFERENCES MONEDAS (COD_MONEDA);
