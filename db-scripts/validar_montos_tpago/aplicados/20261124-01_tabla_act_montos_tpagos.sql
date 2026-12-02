-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.1 | Destino: DESARROLLO
   Script 01: historial de intentos de actualizacion del monto de suscripciones TPago.

   Crea: tabla ACT_MONTOS_TPAGOS, GEN_ACT_MONTOS_TPAGOS, trigger TR_ACT_MONTOS_TPAGOS_BI e
         indices. Un registro por INTENTO que paso la revalidacion (design.md D4/D5), no por link.

   Inverso (rollback, en este orden):
     DROP TRIGGER TR_ACT_MONTOS_TPAGOS_BI;
     DROP TABLE ACT_MONTOS_TPAGOS;
     DROP SEQUENCE GEN_ACT_MONTOS_TPAGOS;
   ===================================================================================== */

CREATE TABLE ACT_MONTOS_TPAGOS (
    COD_ACT_MONTO_TPAGO  INTEGER        NOT NULL,
    COD_LINK_TPAGO       INTEGER        NOT NULL,  -- link de suscripcion actualizado
    LINK_ALIAS           VARCHAR(20)    NOT NULL,  -- subscription_link_alias enviado a Bancard
    COD_CONFIGURACION    INTEGER        NOT NULL,  -- contrato de donde sale el monto nuevo
    COD_CLIENTE          INTEGER,
    MONTO_ANTERIOR       DECIMAL(18, 3) NOT NULL,  -- LINKS_TPAGOS.MONTO antes del intento
    MONTO_NUEVO          DECIMAL(18, 3) NOT NULL,  -- CONFIG_CUOTAS_PERIODICAS.IMPORTE enviado
    ESTADO               VARCHAR(30)    NOT NULL,
    HTTP_STATUS          INTEGER,
    RESPUESTA            BLOB SUB_TYPE 1,          -- respuesta cruda de Bancard
    MENSAJE_ERROR        VARCHAR(500),
    COD_USUARIO          INTEGER        NOT NULL,
    FECHA_HORA           TIMESTAMP      DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT PK_ACT_MONTOS_TPAGOS PRIMARY KEY (COD_ACT_MONTO_TPAGO),
    CONSTRAINT FK_ACT_MONTOS_TPAGOS_LINK FOREIGN KEY (COD_LINK_TPAGO)
        REFERENCES LINKS_TPAGOS (COD_LINK_TPAGO),
    CONSTRAINT FK_ACT_MONTOS_TPAGOS_CONF FOREIGN KEY (COD_CONFIGURACION)
        REFERENCES CONFIG_CUOTAS_PERIODICAS (COD_CONFIGURACION),
    CONSTRAINT FK_ACT_MONTOS_TPAGOS_USU FOREIGN KEY (COD_USUARIO)
        REFERENCES USUARIOS (COD_USUARIO),
    CONSTRAINT CHK_ACT_MONTOS_TPAGOS_ESTADO CHECK (ESTADO IN
        ('ACTUALIZADO', 'SIMULADO', 'ERROR_API', 'ERROR_COMUNICACION'))
);

CREATE SEQUENCE GEN_ACT_MONTOS_TPAGOS;

SET TERM ^ ;

CREATE OR ALTER TRIGGER TR_ACT_MONTOS_TPAGOS_BI FOR ACT_MONTOS_TPAGOS
ACTIVE BEFORE INSERT POSITION 0
AS
BEGIN
  /* Nombre: TR_ACT_MONTOS_TPAGOS_BI
     Descripcion: completa la PK y la fecha si no vienen.
     Ultima modificacion: 2026-11-24 - change dencinaodo-tpagos-validar-montos-contrato */
  IF (NEW.COD_ACT_MONTO_TPAGO IS NULL) THEN
    NEW.COD_ACT_MONTO_TPAGO = NEXT VALUE FOR GEN_ACT_MONTOS_TPAGOS;
  IF (NEW.FECHA_HORA IS NULL) THEN
    NEW.FECHA_HORA = CURRENT_TIMESTAMP;
END^

SET TERM ; ^

CREATE INDEX IDX_ACT_MONTOS_TPAGOS_FECHA ON ACT_MONTOS_TPAGOS (FECHA_HORA);
