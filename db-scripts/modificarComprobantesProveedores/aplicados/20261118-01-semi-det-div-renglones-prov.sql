-- Change: apt-tarea-6854-dividir-renglon-comp-prov | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Objetos nuevos. Staging de los artículos destino al dividir un renglón de un comprobante de
-- proveedor (formulario modificarComprobantesProveedores). Ver design.md Decisión 4.
-- Inverso (después de borrar los SPs 02 a 09, que dependen de la tabla):
--   DROP TABLE SEMI_DET_DIV_RENGLONES_PROV;
--   DROP SEQUENCE GEN_SEMI_DET_DIV_RENGLONES_PROV;
--
-- El lote es el renglón original (COD_COMPROBANTE_PROVEEDOR, ORDEN). Sin FK a
-- DET_COMPROBANTES_PROVEEDORES a propósito: no se agrega una dependencia sobre la tabla real; la
-- existencia del renglón la valida PRV_VAL_RENG_ORIG_DIV_PROV. La clave única también sirve de
-- índice del lote, por eso no se crea un índice aparte.

CREATE TABLE SEMI_DET_DIV_RENGLONES_PROV (
    COD_SEMI_DET_DIV_RENGLON_PROV INTEGER NOT NULL,
    COD_COMPROBANTE_PROVEEDOR     INTEGER NOT NULL,
    ORDEN                         INTEGER NOT NULL,
    COD_ARTICULO                  VARCHAR(50) NOT NULL,
    TOTAL                         NUMERIC(18,3) NOT NULL,
    FECHA_ALTA                    TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT PK_SEMI_DET_DIV_RENGLONES_PROV PRIMARY KEY (COD_SEMI_DET_DIV_RENGLON_PROV),
    CONSTRAINT UQ_SEMI_DET_DIV_RENG_PROV_ART UNIQUE (COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO),
    CONSTRAINT FK_SEMI_DET_DIV_RENG_PROV_ART FOREIGN KEY (COD_ARTICULO) REFERENCES ARTICULOS (COD_ARTICULO)
);

CREATE SEQUENCE GEN_SEMI_DET_DIV_RENGLONES_PROV;
