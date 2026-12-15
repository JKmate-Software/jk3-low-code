-- Change: fl-coberturas-lista-precio | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Agrega COD_LISTA_PRECIO_ART y COD_LISTA_PRECIO_ART_PARTICULAR a COBERTURA, FK a
-- LISTAS_PRECIOS_ARTICULOS (lista de precio de articulos, no LISTA_PRECIO que es de parcelas).
-- Nombre abreviado (ARTICULO -> ART) para respetar el limite de 31 caracteres de Firebird 3 en
-- COD_LISTA_PRECIO_ART_PARTICULAR (31 caracteres exactos); ver firebird-conventions (FK = nombre
-- de la tabla referenciada). Ambas columnas NULLABLE, sin DEFAULT ni NOT NULL, independientes entre
-- si y de LISTA_PRECIO_COBERTURAS (tabla M:N existente, de otro concepto). Aditivo, no destructivo:
-- no requiere rollback (db-scripts/README.md), mismo criterio que 20261103-alter-cobertura-moneda.sql.

ALTER TABLE COBERTURA ADD COD_LISTA_PRECIO_ART INTEGER;
ALTER TABLE COBERTURA ADD COD_LISTA_PRECIO_ART_PARTICULAR INTEGER;

ALTER TABLE COBERTURA
  ADD CONSTRAINT FK_COBERTURA_PRECIO_ART FOREIGN KEY (COD_LISTA_PRECIO_ART) REFERENCES LISTAS_PRECIOS_ARTICULOS (COD_LISTA_PRECIO_ARTICULO);
ALTER TABLE COBERTURA
  ADD CONSTRAINT FK_COBERTURA_PRECIO_ART_PART FOREIGN KEY (COD_LISTA_PRECIO_ART_PARTICULAR) REFERENCES LISTAS_PRECIOS_ARTICULOS (COD_LISTA_PRECIO_ARTICULO);
