-- Change: fl-agregar-cod-lista-precio-ref-part | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Agrega COD_LISTA_PRECIO_REF_PART a LISTAS_PRECIOS_ARTICULOS: auto-referencia (otra lista de
-- precios de artículos) usada como lista de precio de referencia para clientes particulares.
-- Columna NULLABLE, sin DEFAULT. Aditivo, no destructivo: no requiere rollback (db-scripts/README.md).
-- DROP inverso: ALTER TABLE LISTAS_PRECIOS_ARTICULOS DROP CONSTRAINT FK_LISTAS_PRECIOS_ART_REF_PART;
--               ALTER TABLE LISTAS_PRECIOS_ARTICULOS DROP COD_LISTA_PRECIO_REF_PART;

ALTER TABLE LISTAS_PRECIOS_ARTICULOS ADD COD_LISTA_PRECIO_REF_PART INTEGER;

ALTER TABLE LISTAS_PRECIOS_ARTICULOS
  ADD CONSTRAINT FK_LISTAS_PRECIOS_ART_REF_PART FOREIGN KEY (COD_LISTA_PRECIO_REF_PART)
  REFERENCES LISTAS_PRECIOS_ARTICULOS (COD_LISTA_PRECIO_ARTICULO);
