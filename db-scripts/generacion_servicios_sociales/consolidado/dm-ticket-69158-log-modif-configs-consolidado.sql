-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158)
-- SCRIPT CONSOLIDADO (2026-10-21, actualizado 2026-10-22): estado final de los objetos de BD del
-- change, para una base donde no se corrió ninguno de sus scripts (p. ej. Plenitud). Reemplaza, en
-- ese caso, a los scripts 01 a 09 (20261019-tabla/sp-ins/sp-get, 20261020-alter-agregar-cat-mensaje/
-- sp-ins/sp-get/alter-quitar-causa, y 08-check-pedido-alfanumerico/09-sp-ins del 2026-10-22): crea
-- la tabla ya con COD_CATEGORIA_MENSAJE, sin la columna CAUSA ni el DELETE, y con N° Pedido
-- alfanumérico (letras, dígitos y guion, en mayúsculas).
-- En una base donde ya se corrió la versión del 2026-10-21 de este consolidado (N° Pedido solo
-- dígitos), NO correr este: correr aplicados/20261022-alter-log-modif-configs-check-pedido-alfanumerico.sql
-- y aplicados/20261022-sp-ins-log-modif-config.sql (scripts 08 y 09; sin su primera línea de registro).
-- NO correr en DESARROLLO ni en una base donde ya se aplicaron esos scripts (los CREATE fallan).
-- Antes de correrlo, verificar que LOG_MODIF_CONFIGS y GEN_LOG_MODIF_CONFIGS no existen.
-- Objetos nuevos: secuencia GEN_LOG_MODIF_CONFIGS, tabla LOG_MODIF_CONFIGS, índice
-- IDX_LOG_MODIF_CONFIGS_CFG_FEC, trigger LOG_MODIF_CONFIGS_BI, SPs PROC_INS_LOG_MODIF_CONFIG y
-- PROC_GET_LOG_MODIF_CONFIG. No modifica ningún objeto existente (CAT_MENSAJE, USUARIOS y
-- CONFIG_CUOTAS_PERIODICAS solo se referencian por FK).
-- Inverso (orden): DROP PROCEDURE PROC_GET_LOG_MODIF_CONFIG; DROP PROCEDURE PROC_INS_LOG_MODIF_CONFIG;
--   DROP TABLE LOG_MODIF_CONFIGS; DROP SEQUENCE GEN_LOG_MODIF_CONFIGS;
-- CREATE TABLE/SEQUENCE/INDEX no son idempotentes: si falla a mitad, revisar qué quedó creado antes
-- de volver a correrlo.
-- Después de correrlo, en esa instancia: webservices PROC_INS_LOG_MODIF_CONFIG
-- (@P_COD_CONFIGURACION, @P_COD_USUARIO, @P_COD_CATEGORIA_MENSAJE, @P_NRO_PEDIDO) y
-- PROC_GET_LOG_MODIF_CONFIG (@P_COD_CONFIGURACION), linkeados a 111161007 y 1000010134.

CREATE SEQUENCE GEN_LOG_MODIF_CONFIGS;

CREATE TABLE LOG_MODIF_CONFIGS (
    COD_LOG_MODIF_CONFIG INTEGER NOT NULL,
    COD_CONFIGURACION INTEGER NOT NULL,
    FECHA_HORA TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    COD_USUARIO INTEGER NOT NULL,
    NRO_PEDIDO VARCHAR(20) NOT NULL,
    COD_CATEGORIA_MENSAJE INTEGER NOT NULL,
    CONSTRAINT PK_LOG_MODIF_CONFIGS PRIMARY KEY (COD_LOG_MODIF_CONFIG),
    CONSTRAINT FK_LOG_MODIF_CONFIGS_CFG FOREIGN KEY (COD_CONFIGURACION)
        REFERENCES CONFIG_CUOTAS_PERIODICAS (COD_CONFIGURACION),
    CONSTRAINT FK_LOG_MODIF_CONFIGS_USUARIO FOREIGN KEY (COD_USUARIO)
        REFERENCES USUARIOS (COD_USUARIO),
    CONSTRAINT FK_LOG_MODIF_CONFIGS_CAT_MSJ FOREIGN KEY (COD_CATEGORIA_MENSAJE)
        REFERENCES CAT_MENSAJE (COD_CATEGORIA_MENSAJE),
    CONSTRAINT CHK_LOG_MODIF_CONFIGS_PEDIDO CHECK (NRO_PEDIDO SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\')
);

CREATE INDEX IDX_LOG_MODIF_CONFIGS_CFG_FEC ON LOG_MODIF_CONFIGS (COD_CONFIGURACION, FECHA_HORA);

SET TERM ^ ;

CREATE OR ALTER TRIGGER LOG_MODIF_CONFIGS_BI FOR LOG_MODIF_CONFIGS
ACTIVE BEFORE INSERT POSITION 0
AS
/*
  Nombre: LOG_MODIF_CONFIGS_BI
  Descripción: Autonumera COD_LOG_MODIF_CONFIG con GEN_LOG_MODIF_CONFIGS.
  Última modificación: 2026-10-16
*/
BEGIN
  IF (NEW.COD_LOG_MODIF_CONFIG IS NULL) THEN
    NEW.COD_LOG_MODIF_CONFIG = NEXT VALUE FOR GEN_LOG_MODIF_CONFIGS;
END^

SET TERM ; ^

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_LOG_MODIF_CONFIG (
    P_COD_CONFIGURACION INTEGER,
    P_COD_USUARIO INTEGER,
    P_COD_CATEGORIA_MENSAJE INTEGER,
    P_NRO_PEDIDO VARCHAR(100)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_INS_LOG_MODIF_CONFIG
  Descripción: Registra en LOG_MODIF_CONFIGS una modificación de la afiliación P_COD_CONFIGURACION
    hecha por P_COD_USUARIO, con su causa (categoría de CAT_MENSAJE) y N° de pedido. FECHA_HORA la
    pone el servidor. El N° de pedido se guarda en mayúsculas y admite letras, dígitos y guion.
    Valida las mismas reglas que los constraints de la tabla y devuelve RESULTADO = 0 con
    MENSAJE_ERROR en vez de dejar que falle el INSERT. P_NRO_PEDIDO es más largo que la columna
    para poder informar el exceso en lugar de truncar o fallar en la conversión.
  Última modificación: 2026-10-22
*/
DECLARE VARIABLE V_NRO_PEDIDO VARCHAR(100);
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';
  V_NRO_PEDIDO = UPPER(TRIM(COALESCE(:P_NRO_PEDIDO, '')));

  IF (:P_COD_CONFIGURACION IS NULL OR NOT EXISTS (
        SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS C
        WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION)) THEN
  BEGIN
    MENSAJE_ERROR = 'La afiliación indicada no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_USUARIO IS NULL OR NOT EXISTS (
        SELECT 1 FROM USUARIOS U
        WHERE U.COD_USUARIO = :P_COD_USUARIO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El usuario indicado no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_CATEGORIA_MENSAJE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe seleccionar la causa de la modificación.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (
        SELECT 1 FROM CAT_MENSAJE M
        WHERE M.COD_CATEGORIA_MENSAJE = :P_COD_CATEGORIA_MENSAJE)) THEN
  BEGIN
    MENSAJE_ERROR = 'La causa seleccionada no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:V_NRO_PEDIDO = '') THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el N° de pedido.';
    SUSPEND;
    EXIT;
  END

  IF (:V_NRO_PEDIDO NOT SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\') THEN
  BEGIN
    MENSAJE_ERROR = 'El N° de pedido solo puede contener letras, dígitos y guiones.';
    SUSPEND;
    EXIT;
  END

  IF (CHAR_LENGTH(:V_NRO_PEDIDO) > 20) THEN
  BEGIN
    MENSAJE_ERROR = 'El N° de pedido no puede superar los 20 caracteres.';
    SUSPEND;
    EXIT;
  END

  INSERT INTO LOG_MODIF_CONFIGS (COD_CONFIGURACION, COD_USUARIO, COD_CATEGORIA_MENSAJE, NRO_PEDIDO)
  VALUES (:P_COD_CONFIGURACION, :P_COD_USUARIO, :P_COD_CATEGORIA_MENSAJE, :V_NRO_PEDIDO);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_LOG_MODIF_CONFIG (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    FECHA_HORA TIMESTAMP,
    COD_USUARIO INTEGER,
    USUARIO VARCHAR(50),
    COD_CATEGORIA_MENSAJE INTEGER,
    CAUSA VARCHAR(50),
    NRO_PEDIDO VARCHAR(20)
)
AS
/*
  Nombre: PROC_GET_LOG_MODIF_CONFIG
  Descripción: Todas las modificaciones registradas en LOG_MODIF_CONFIGS para la afiliación
    P_COD_CONFIGURACION, de la más reciente a la más antigua, con el nombre del usuario y la
    descripción de la causa (CAT_MENSAJE.CATEGORIA). Consulta de grilla: sin RESULTADO/MENSAJE_ERROR.
  Última modificación: 2026-10-20
*/
BEGIN
  FOR
    SELECT L.FECHA_HORA, L.COD_USUARIO, U.NOMBRE, L.COD_CATEGORIA_MENSAJE, M.CATEGORIA, L.NRO_PEDIDO
    FROM LOG_MODIF_CONFIGS L
    LEFT JOIN USUARIOS U ON U.COD_USUARIO = L.COD_USUARIO
    LEFT JOIN CAT_MENSAJE M ON M.COD_CATEGORIA_MENSAJE = L.COD_CATEGORIA_MENSAJE
    WHERE L.COD_CONFIGURACION = :P_COD_CONFIGURACION
    ORDER BY L.FECHA_HORA DESC
    INTO :FECHA_HORA, :COD_USUARIO, :USUARIO, :COD_CATEGORIA_MENSAJE, :CAUSA, :NRO_PEDIDO
  DO
    SUSPEND;
END^

SET TERM ; ^
