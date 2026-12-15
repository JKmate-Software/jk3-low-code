-- Change: dm-ticket-69158-causa-nro-pedido-modif-config | Task: 11.3 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-22
-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158) | Task: 11.3
-- Ajuste del cliente (2026-10-22): N° Pedido alfanumérico (letras, dígitos y guion), guardado en
-- mayúsculas, máx. 20 caracteres. Misma firma: el webservice homónimo no cambia. Lo consume solo
-- Generación de Servicios Sociales (111161007).
-- También sirve en una base donde ya se corrió la versión anterior del consolidado.
-- Respaldo: rollback/20261022-08-09-log-modif-configs-pedido-alfanumerico-rollback.sql.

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
