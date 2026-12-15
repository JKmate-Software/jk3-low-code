-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158) | Tasks: 9.1 (respaldo de 9.2-9.5)
-- Respaldo de los scripts 04, 05, 06 y 07 (Causa como categoría de CAT_MENSAJE). Deja
-- LOG_MODIF_CONFIGS, PROC_INS_LOG_MODIF_CONFIG y PROC_GET_LOG_MODIF_CONFIG como estaban el
-- 2026-10-20 antes del cambio, incluidas las 6 filas de prueba de DESARROLLO.
-- Cuerpos de los SPs: los aplicados el 2026-10-19 (aplicados/20261019-sp-*.sql), verificados
-- iguales al extract_ddl del 2026-10-20. No se extrajo con isql -x: los únicos literales acentuados
-- son mensajes, no se comparan contra datos, así que UTF-8 sirve (igual que los aplicados).
-- Pensado para revertir los 4 scripts aplicados completos. Si se aplicaron solo algunos, correr
-- solo los pasos que correspondan:
--   - sin 07: saltear los pasos 1 (CAUSA sigue existiendo) y 7;
--   - sin 05/06: saltear los pasos 2 y 3.

-- 1. Volver a crear CAUSA (nullable hasta recargar las filas) y su CHECK (2 sentencias)
ALTER TABLE LOG_MODIF_CONFIGS ADD CAUSA VARCHAR(200);

ALTER TABLE LOG_MODIF_CONFIGS ADD CONSTRAINT CHK_LOG_MODIF_CONFIGS_CAUSA CHECK (TRIM(CAUSA) <> '');

-- 2. PROC_INS_LOG_MODIF_CONFIG anterior
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_LOG_MODIF_CONFIG (
    P_COD_CONFIGURACION INTEGER,
    P_COD_USUARIO INTEGER,
    P_CAUSA VARCHAR(500),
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
    hecha por P_COD_USUARIO, con su causa y N° de pedido. FECHA_HORA la pone el servidor.
    Valida las mismas reglas que los constraints de la tabla y devuelve RESULTADO = 0 con
    MENSAJE_ERROR en vez de dejar que falle el INSERT. Los parámetros de texto son más largos que
    las columnas para poder informar el exceso en lugar de truncar o fallar en la conversión.
  Última modificación: 2026-10-19
*/
DECLARE VARIABLE V_CAUSA VARCHAR(500);
DECLARE VARIABLE V_NRO_PEDIDO VARCHAR(100);
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';
  V_CAUSA = TRIM(COALESCE(:P_CAUSA, ''));
  V_NRO_PEDIDO = TRIM(COALESCE(:P_NRO_PEDIDO, ''));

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

  IF (:V_CAUSA = '') THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar la causa de la modificación.';
    SUSPEND;
    EXIT;
  END

  IF (CHAR_LENGTH(:V_CAUSA) > 200) THEN
  BEGIN
    MENSAJE_ERROR = 'La causa no puede superar los 200 caracteres.';
    SUSPEND;
    EXIT;
  END

  IF (:V_NRO_PEDIDO = '') THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el N° de pedido.';
    SUSPEND;
    EXIT;
  END

  IF (:V_NRO_PEDIDO NOT SIMILAR TO '[0-9]+') THEN
  BEGIN
    MENSAJE_ERROR = 'El N° de pedido solo puede contener dígitos.';
    SUSPEND;
    EXIT;
  END

  IF (CHAR_LENGTH(:V_NRO_PEDIDO) > 20) THEN
  BEGIN
    MENSAJE_ERROR = 'El N° de pedido no puede superar los 20 dígitos.';
    SUSPEND;
    EXIT;
  END

  INSERT INTO LOG_MODIF_CONFIGS (COD_CONFIGURACION, COD_USUARIO, CAUSA, NRO_PEDIDO)
  VALUES (:P_COD_CONFIGURACION, :P_COD_USUARIO, :V_CAUSA, :V_NRO_PEDIDO);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^

-- 3. PROC_GET_LOG_MODIF_CONFIG anterior
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_LOG_MODIF_CONFIG (
    P_COD_CONFIGURACION INTEGER,
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE
)
RETURNS (
    FECHA_HORA TIMESTAMP,
    COD_USUARIO INTEGER,
    USUARIO VARCHAR(50),
    CAUSA VARCHAR(200),
    NRO_PEDIDO VARCHAR(20)
)
AS
/*
  Nombre: PROC_GET_LOG_MODIF_CONFIG
  Descripción: Modificaciones registradas en LOG_MODIF_CONFIGS para la afiliación
    P_COD_CONFIGURACION entre P_FECHA_DESDE y P_FECHA_HASTA, ambos días inclusive, de la más
    reciente a la más antigua. Consulta de grilla: sin RESULTADO/MENSAJE_ERROR.
  Última modificación: 2026-10-16
*/
BEGIN
  FOR
    SELECT L.FECHA_HORA, L.COD_USUARIO, U.NOMBRE, L.CAUSA, L.NRO_PEDIDO
    FROM LOG_MODIF_CONFIGS L
    LEFT JOIN USUARIOS U ON U.COD_USUARIO = L.COD_USUARIO
    WHERE L.COD_CONFIGURACION = :P_COD_CONFIGURACION
      AND L.FECHA_HORA >= :P_FECHA_DESDE
      AND L.FECHA_HORA < DATEADD(1 DAY TO :P_FECHA_HASTA)
    ORDER BY L.FECHA_HORA DESC
    INTO :FECHA_HORA, :COD_USUARIO, :USUARIO, :CAUSA, :NRO_PEDIDO
  DO
    SUSPEND;
END^

SET TERM ; ^

-- 4. Quitar las filas grabadas con el esquema nuevo
DELETE FROM LOG_MODIF_CONFIGS;

COMMIT;

-- 5. Quitar la FK y la columna nueva
ALTER TABLE LOG_MODIF_CONFIGS DROP CONSTRAINT FK_LOG_MODIF_CONFIGS_CAT_MSJ;

ALTER TABLE LOG_MODIF_CONFIGS DROP COD_CATEGORIA_MENSAJE;

-- 6. Filas de prueba previas (con su PK original; el trigger solo numera si viene NULL)
INSERT INTO LOG_MODIF_CONFIGS (COD_LOG_MODIF_CONFIG, COD_CONFIGURACION, FECHA_HORA, COD_USUARIO, CAUSA, NRO_PEDIDO)
VALUES (1, 652201, '2026-10-20 09:11:53.071', 1073742443, 'Prueba generar', '000123');
INSERT INTO LOG_MODIF_CONFIGS (COD_LOG_MODIF_CONFIG, COD_CONFIGURACION, FECHA_HORA, COD_USUARIO, CAUSA, NRO_PEDIDO)
VALUES (2, 644353, '2026-10-20 09:14:37.803', 1073742443, 'PRUEBA GENERAR RENOVACION', '123456');
INSERT INTO LOG_MODIF_CONFIGS (COD_LOG_MODIF_CONFIG, COD_CONFIGURACION, FECHA_HORA, COD_USUARIO, CAUSA, NRO_PEDIDO)
VALUES (3, 639129, '2026-10-20 09:17:36.742', 1073742443, 'PRUEBA RECUPERO', '852369');
INSERT INTO LOG_MODIF_CONFIGS (COD_LOG_MODIF_CONFIG, COD_CONFIGURACION, FECHA_HORA, COD_USUARIO, CAUSA, NRO_PEDIDO)
VALUES (4, 643270, '2026-10-20 09:21:06.279', 1073742443, 'prueba dar de baja', '753159');
INSERT INTO LOG_MODIF_CONFIGS (COD_LOG_MODIF_CONFIG, COD_CONFIGURACION, FECHA_HORA, COD_USUARIO, CAUSA, NRO_PEDIDO)
VALUES (5, 652201, '2026-10-20 09:27:37.583', 1073742443, 'PRUEBA BAJA AUTOMATICA', '456987');
INSERT INTO LOG_MODIF_CONFIGS (COD_LOG_MODIF_CONFIG, COD_CONFIGURACION, FECHA_HORA, COD_USUARIO, CAUSA, NRO_PEDIDO)
VALUES (6, 652201, '2026-10-20 09:28:26.310', 1073742443, 'PRUEBA BAJA AUTOMATICA', '456987');

COMMIT;

-- 7. CAUSA vuelve a ser NOT NULL (Firebird 3+)
ALTER TABLE LOG_MODIF_CONFIGS ALTER COLUMN CAUSA SET NOT NULL;
