-- Change OpenSpec: amo-parcelas-contiguas-jk3
-- Tabla semitemporal para PROC_DATOS_PARCELAS_CONTIG_JK3 (patrón SEMI_ estándar).
-- Nombre: SEMI_PARCELAS_CONTIG (20 caracteres, dentro del límite de 31 de Firebird 3).
--
-- NOTA (2026-09-24): incluye INHUMADOS, agregado originalmente vía ALTER TABLE en
-- db-scripts/parcelas_contiguas/aplicados/20260922-003-agregar-inhumados.sql. Este archivo se
-- actualizó para que un CREATE de cero (otra instancia) no dependa de correr el script 003 aparte.

CREATE TABLE SEMI_PARCELAS_CONTIG (
    TRANSACCION       INTEGER NOT NULL,
    FILA              SMALLINT,
    COLUMNA           SMALLINT,
    COD_PARCELA       INTEGER,
    LEGAJO            VARCHAR(20) CHARACTER SET ISO8859_1,
    SALIDA_PARCELA    VARCHAR(200) CHARACTER SET ISO8859_1,
    ESTADO_PARCELA    VARCHAR(20) CHARACTER SET ISO8859_1,
    NIVELES_VEND      VARCHAR(20) CHARACTER SET ISO8859_1,
    NIVELES_OCUP      VARCHAR(20) CHARACTER SET ISO8859_1,
    PROPUESTAS        VARCHAR(40) CHARACTER SET ISO8859_1,
    COLOR_WEB         VARCHAR(7) CHARACTER SET ISO8859_1,
    ES_ORIGEN         SMALLINT NOT NULL,
    ES_MISMA_MANZANA  SMALLINT NOT NULL,
    INHUMADOS         VARCHAR(500) CHARACTER SET ISO8859_1
);

CREATE INDEX IDX_SEMI_PARCELAS_CONTIG_TRX ON SEMI_PARCELAS_CONTIG (TRANSACCION);
