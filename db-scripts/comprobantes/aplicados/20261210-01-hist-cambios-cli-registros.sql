-- Change: ap-tarea-7171-auditar-bloquear-cliente-fe | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-10
-- Change: ap-tarea-7171-auditar-bloquear-cliente-fe | Tarea JKmate #7171
-- Historial de cambios de cliente en COMPROBANTES.
-- Objetos nuevos: GEN_HIST_CAMBIOS_CLI_REGISTROS, HIST_CAMBIOS_CLI_REGISTROS (+ PK e indices),
--                 PRV_INS_HIST_CAMBIO_CLI_REG.
-- Inverso (aplicar despues de quitar los triggers de 02 y 03):
--   DROP PROCEDURE PRV_INS_HIST_CAMBIO_CLI_REG;
--   DROP TABLE HIST_CAMBIOS_CLI_REGISTROS;
--   DROP SEQUENCE GEN_HIST_CAMBIOS_CLI_REGISTROS;

CREATE SEQUENCE GEN_HIST_CAMBIOS_CLI_REGISTROS;

CREATE TABLE HIST_CAMBIOS_CLI_REGISTROS (
    COD_HIST_CAMBIOS_CLI_REGISTROS BIGINT NOT NULL,
    NOMBRE_TABLA                   VARCHAR(31) NOT NULL,
    COD_TALONARIO                  INTEGER,
    NRO_COMPROBANTE                VARCHAR(15),
    CAMPO                          VARCHAR(31) NOT NULL,
    VALOR_ANTERIOR                 VARCHAR(100),
    VALOR_NUEVO                    VARCHAR(100),
    FECHA_HORA                     TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    USUARIO_BASE                   VARCHAR(63),
    USUARIO_SISTEMA                VARCHAR(30),
    CLIENT_ADDRESS                 VARCHAR(255),
    CLIENT_HOST                    VARCHAR(255),
    CLIENT_PROCESS                 VARCHAR(255),
    NRO_TRANSACCION                BIGINT,
    NRO_CONEXION                   BIGINT
);

ALTER TABLE HIST_CAMBIOS_CLI_REGISTROS
  ADD CONSTRAINT PK_HIST_CAMBIOS_CLI_REGISTROS PRIMARY KEY (COD_HIST_CAMBIOS_CLI_REGISTROS);

CREATE INDEX IDX_HIST_CAMB_CLI_REG_COMP ON HIST_CAMBIOS_CLI_REGISTROS (COD_TALONARIO, NRO_COMPROBANTE);

CREATE INDEX IDX_HIST_CAMB_CLI_REG_FECHA ON HIST_CAMBIOS_CLI_REGISTROS (FECHA_HORA);

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_INS_HIST_CAMBIO_CLI_REG (
    P_NOMBRE_TABLA    VARCHAR(31),
    P_COD_TALONARIO   INTEGER,
    P_NRO_COMPROBANTE VARCHAR(15),
    P_CAMPO           VARCHAR(31),
    P_VALOR_ANTERIOR  VARCHAR(100),
    P_VALOR_NUEVO     VARCHAR(100)
)
AS
/*
  Nombre: PRV_INS_HIST_CAMBIO_CLI_REG
  Descripcion: Inserta una fila en HIST_CAMBIOS_CLI_REGISTROS con el campo cambiado y el
               contexto de la sesion (usuario de base, usuario del sistema si la sesion lo
               publica en USER_SESSION.COD_USUARIO, IP, maquina, proceso, transaccion y
               conexion). Lo usa TR_COMPROBANTES_AU_HIST_CLI.
  Precondiciones: el llamador ya verifico que el valor cambio. P_NOMBRE_TABLA y P_CAMPO no nulos.
  Postcondiciones: una fila nueva en HIST_CAMBIOS_CLI_REGISTROS. La captura de contexto no
                   puede fallar: solo lee RDB$GET_CONTEXT (nulo si no existe) y trunca a la
                   longitud de cada columna, sin conversiones a numero.
  Ultima modificacion: 2026-12-10 - ap-tarea-7171-auditar-bloquear-cliente-fe
*/
BEGIN
  INSERT INTO HIST_CAMBIOS_CLI_REGISTROS (
    COD_HIST_CAMBIOS_CLI_REGISTROS,
    NOMBRE_TABLA,
    COD_TALONARIO,
    NRO_COMPROBANTE,
    CAMPO,
    VALOR_ANTERIOR,
    VALOR_NUEVO,
    FECHA_HORA,
    USUARIO_BASE,
    USUARIO_SISTEMA,
    CLIENT_ADDRESS,
    CLIENT_HOST,
    CLIENT_PROCESS,
    NRO_TRANSACCION,
    NRO_CONEXION
  )
  VALUES (
    NEXT VALUE FOR GEN_HIST_CAMBIOS_CLI_REGISTROS,
    :P_NOMBRE_TABLA,
    :P_COD_TALONARIO,
    :P_NRO_COMPROBANTE,
    :P_CAMPO,
    :P_VALOR_ANTERIOR,
    :P_VALOR_NUEVO,
    CURRENT_TIMESTAMP,
    SUBSTRING(CURRENT_USER FROM 1 FOR 63),
    SUBSTRING(RDB$GET_CONTEXT('USER_SESSION', 'COD_USUARIO') FROM 1 FOR 30),
    SUBSTRING(RDB$GET_CONTEXT('SYSTEM', 'CLIENT_ADDRESS') FROM 1 FOR 255),
    SUBSTRING(RDB$GET_CONTEXT('SYSTEM', 'CLIENT_HOST') FROM 1 FOR 255),
    SUBSTRING(RDB$GET_CONTEXT('SYSTEM', 'CLIENT_PROCESS') FROM 1 FOR 255),
    CURRENT_TRANSACTION,
    CURRENT_CONNECTION
  );
END^

SET TERM ; ^
