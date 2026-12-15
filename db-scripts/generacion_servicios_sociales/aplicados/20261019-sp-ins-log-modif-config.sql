-- Change: dm-ticket-69158-causa-nro-pedido-modif-config | Task: 2.2 | Server: manual | Aplicado: 2026-10-19
-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158)
-- SP nuevo. Lo consume Generación de Servicios Sociales (111161007) vía el webservice homónimo,
-- solo con PRJ_PLENITUD, después de cada modificación exitosa de una afiliación existente.
-- Requiere 01-tabla-log-modif-configs.sql. No modifica ningún SP existente.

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
