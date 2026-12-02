-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.6 | Destino: DESARROLLO
   Script 06: PROC_INS_ACT_MONTO_TPAGO (NUEVO, publico, lo invoca la funcion externa
   LINKS_TPAGOS despues de cada intento hacia Bancard).
   Requiere el script 01 (ACT_MONTOS_TPAGOS).

   Unico efecto sobre datos existentes del change: con P_ESTADO = 'ACTUALIZADO' hace
   UPDATE LINKS_TPAGOS SET MONTO = P_MONTO_NUEVO (design.md D6).

   Inverso:
     DROP PROCEDURE PROC_INS_ACT_MONTO_TPAGO;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_ACT_MONTO_TPAGO (
    P_COD_LINK_TPAGO INTEGER,
    P_COD_CONFIGURACION INTEGER,
    P_COD_CLIENTE INTEGER,
    P_LINK_ALIAS VARCHAR(20),
    P_MONTO_ANTERIOR DECIMAL(18, 3),
    P_MONTO_NUEVO DECIMAL(18, 3),
    P_ESTADO VARCHAR(30),
    P_HTTP_STATUS INTEGER,
    P_RESPUESTA BLOB SUB_TYPE 1,
    P_MENSAJE_ERROR VARCHAR(500),
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_ACT_MONTO_TPAGO INTEGER
)
AS
BEGIN
  /* Nombre: PROC_INS_ACT_MONTO_TPAGO
     Descripcion: registra en ACT_MONTOS_TPAGOS un intento de actualizacion del monto de una
       suscripcion TPago. Solo con P_ESTADO = 'ACTUALIZADO' (Bancard acepto) sincroniza
       LINKS_TPAGOS.MONTO al monto nuevo; con SIMULADO o con error no lo toca (design.md D6).
       No revalida la regla de actualizacion: Bancard ya respondio y el registro tiene que
       reflejarlo. Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-11-24 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  COD_ACT_MONTO_TPAGO = NULL;

  IF (COALESCE(:P_ESTADO, '') NOT IN ('ACTUALIZADO', 'SIMULADO', 'ERROR_API', 'ERROR_COMUNICACION')) THEN
  BEGIN
    MENSAJE_ERROR = 'Estado de actualizacion invalido: ' || COALESCE(:P_ESTADO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM USUARIOS U WHERE U.COD_USUARIO = :P_COD_USUARIO)) THEN
  BEGIN
    MENSAJE_ERROR = 'Usuario invalido';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM LINKS_TPAGOS L WHERE L.COD_LINK_TPAGO = :P_COD_LINK_TPAGO)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el link TPago ' || COALESCE(:P_COD_LINK_TPAGO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS S
                 WHERE S.COD_CONFIGURACION = :P_COD_CONFIGURACION)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el contrato ' || COALESCE(:P_COD_CONFIGURACION, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF ((COALESCE(:P_LINK_ALIAS, '') = '') OR (:P_MONTO_ANTERIOR IS NULL)
      OR (COALESCE(:P_MONTO_NUEVO, 0) <= 0)) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan el alias o los montos del intento';
    SUSPEND;
    EXIT;
  END

  COD_ACT_MONTO_TPAGO = NEXT VALUE FOR GEN_ACT_MONTOS_TPAGOS;

  INSERT INTO ACT_MONTOS_TPAGOS (COD_ACT_MONTO_TPAGO, COD_LINK_TPAGO, LINK_ALIAS,
      COD_CONFIGURACION, COD_CLIENTE, MONTO_ANTERIOR, MONTO_NUEVO, ESTADO, HTTP_STATUS,
      RESPUESTA, MENSAJE_ERROR, COD_USUARIO, FECHA_HORA)
  VALUES (:COD_ACT_MONTO_TPAGO, :P_COD_LINK_TPAGO, :P_LINK_ALIAS,
      :P_COD_CONFIGURACION, :P_COD_CLIENTE, :P_MONTO_ANTERIOR, :P_MONTO_NUEVO, :P_ESTADO,
      :P_HTTP_STATUS, :P_RESPUESTA, :P_MENSAJE_ERROR, :P_COD_USUARIO, CURRENT_TIMESTAMP);

  IF (:P_ESTADO = 'ACTUALIZADO') THEN
    UPDATE LINKS_TPAGOS L
    SET L.MONTO = :P_MONTO_NUEVO
    WHERE L.COD_LINK_TPAGO = :P_COD_LINK_TPAGO;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
