-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158) | Tasks: 11.1 (respaldo de 11.2-11.3)
-- Respaldo de los scripts 08 y 09 (N° Pedido alfanumérico). Deja CHK_LOG_MODIF_CONFIGS_PEDIDO y
-- PROC_INS_LOG_MODIF_CONFIG como estaban el 2026-10-22, antes del cambio (solo dígitos).
-- Regla del CHECK tomada de RDB$TRIGGERS (RDB$TRIGGER_SOURCE) y cuerpo del SP de extract_ddl, ambos
-- del 2026-10-22. No se extrajo con isql -x: los únicos literales acentuados son mensajes, no se
-- comparan contra datos, así que UTF-8 sirve (igual que los aplicados).
-- El paso 1 falla si LOG_MODIF_CONFIGS ya tiene filas con letras o guiones en NRO_PEDIDO: antes de
-- revertir, revisar esas filas (SELECT ... WHERE NRO_PEDIDO NOT SIMILAR TO '[0-9]+') y decidir qué
-- hacer con ellas.
-- Si se aplicó solo el 08, correr solo el paso 1; si solo el 09, solo el paso 2.

-- 1. CHECK anterior (2 sentencias)
ALTER TABLE LOG_MODIF_CONFIGS DROP CONSTRAINT CHK_LOG_MODIF_CONFIGS_PEDIDO;

ALTER TABLE LOG_MODIF_CONFIGS ADD CONSTRAINT CHK_LOG_MODIF_CONFIGS_PEDIDO CHECK (NRO_PEDIDO SIMILAR TO '[0-9]+');

-- 2. PROC_INS_LOG_MODIF_CONFIG anterior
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
    pone el servidor. Valida las mismas reglas que los constraints de la tabla y devuelve
    RESULTADO = 0 con MENSAJE_ERROR en vez de dejar que falle el INSERT. P_NRO_PEDIDO es más largo
    que la columna para poder informar el exceso en lugar de truncar o fallar en la conversión.
  Última modificación: 2026-10-20
*/
DECLARE VARIABLE V_NRO_PEDIDO VARCHAR(100);
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';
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

  INSERT INTO LOG_MODIF_CONFIGS (COD_CONFIGURACION, COD_USUARIO, COD_CATEGORIA_MENSAJE, NRO_PEDIDO)
  VALUES (:P_COD_CONFIGURACION, :P_COD_USUARIO, :P_COD_CATEGORIA_MENSAJE, :V_NRO_PEDIDO);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
