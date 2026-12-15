-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.1 | Server: manual | Aplicado: 2026-09-25
-- Change: ap-ticket-73367-imputar-nc-multiples-facturas | Task: 1.1
-- Staging para imputar una NC de proveedor en Cuenta Corriente a varias facturas al grabarla
-- desde ordenescompra (1002011537). Ver design.md D2/D3.
--
-- FILTRO_IMPUTACION en SEMI_COMPROBANTES_PROVEEDORES: nullable (identifica el lote = SEMI_IMPUTACIONES_NC_PROV.FILTRO). Ningun SP inserta en esa tabla sin lista de
-- columnas ni usa SELECT * sobre ella (verificado en RDB$PROCEDURES durante la propuesta).
--
-- El indice por FILTRO lo provee UQ_SEMI_IMPUT_NC_PROV_FAC (FILTRO es su primera columna), por eso
-- no se crea un indice aparte.

ALTER TABLE SEMI_COMPROBANTES_PROVEEDORES ADD FILTRO_IMPUTACION INTEGER;

CREATE TABLE SEMI_IMPUTACIONES_NC_PROV (
    COD_SEMI_IMPUTACION_NC_PROV INTEGER NOT NULL,
    FILTRO                      INTEGER NOT NULL,
    COD_COMPROBANTE_FACTURA     INTEGER NOT NULL,
    NRO_COMPROBANTE             CHAR(15),
    FECHA                       DATE,
    FECHA_VENCIMIENTO           DATE,
    SALDO                       DECIMAL(18,3) NOT NULL,
    SELECCIONADO                SMALLINT DEFAULT 0 NOT NULL,
    MONTO                       DECIMAL(18,3) DEFAULT 0 NOT NULL,
    CONSTRAINT PK_SEMI_IMPUTACIONES_NC_PROV PRIMARY KEY (COD_SEMI_IMPUTACION_NC_PROV),
    CONSTRAINT UQ_SEMI_IMPUT_NC_PROV_FAC UNIQUE (FILTRO, COD_COMPROBANTE_FACTURA)
);

CREATE SEQUENCE GEN_SEMI_IMPUTACIONES_NC_PROV;
