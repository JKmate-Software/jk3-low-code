-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 8.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-12-02 (verificado contra la base el 2026-12-08)
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 8.1 | Destino: DESARROLLO
   Script 15: tabla BANCARD_MONTOS_TPAGOS (design.md D10).
   Guarda, por link de suscripcion, el ultimo monto que Bancard informa que esta debitando
   (servicio GET subscribers_report/{link_alias}), cuando se consulto y si la consulta salio bien.
   Una fila por link (la PK es COD_LINK_TPAGO). LINKS_TPAGOS.MONTO NO es confiable: el sistema
   no esta bien actualizado, por eso el monto de referencia pasa a ser este.

   Inverso:
     DROP TABLE BANCARD_MONTOS_TPAGOS;
   ===================================================================================== */

CREATE TABLE BANCARD_MONTOS_TPAGOS (
    COD_LINK_TPAGO       INTEGER        NOT NULL,
    LINK_ALIAS           VARCHAR(20)    NOT NULL,
    MONTO_BANCARD        DECIMAL(18, 3),            -- ultimo monto confirmado por Bancard (NULL si nunca se obtuvo)
    ESTADO_CONSULTA      VARCHAR(30)    NOT NULL,   -- resultado de la ULTIMA consulta
    HTTP_STATUS          INTEGER,
    MENSAJE_ERROR        VARCHAR(500),
    FECHA_HORA_CONSULTA  TIMESTAMP      DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT PK_BANCARD_MONTOS_TPAGOS PRIMARY KEY (COD_LINK_TPAGO),
    CONSTRAINT FK_BANCARD_MONTOS_TPAGOS_LINK FOREIGN KEY (COD_LINK_TPAGO)
        REFERENCES LINKS_TPAGOS (COD_LINK_TPAGO),
    CONSTRAINT CHK_BANCARD_MONTOS_ESTADO CHECK (ESTADO_CONSULTA IN
        ('OK', 'NO_ENCONTRADO', 'ERROR_API', 'ERROR_COMUNICACION'))
);

CREATE INDEX IDX_BANCARD_MONTOS_TPAGOS_FECHA ON BANCARD_MONTOS_TPAGOS (FECHA_HORA_CONSULTA);
