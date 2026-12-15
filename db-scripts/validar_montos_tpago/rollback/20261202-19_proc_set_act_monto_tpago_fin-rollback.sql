/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Rollback del script 19
   Version vigente de PROC_SET_ACT_MONTO_TPAGO_FIN antes del script 19 (2026-12-02) = la aplicada en
   aplicados/20261125-13_proc_set_act_monto_tpago_fin.sql. Ejecutable: restaura esa version (misma firma).
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_ACT_MONTO_TPAGO_FIN (
    P_COD_ACT_MONTO_TPAGO INTEGER,
    P_ESTADO VARCHAR(30),
    P_HTTP_STATUS INTEGER,
    P_RESPUESTA BLOB SUB_TYPE 1,
    P_MENSAJE_ERROR VARCHAR(500)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_ESTADO VARCHAR(30);
DECLARE VARIABLE V_COD_LINK INTEGER;
DECLARE VARIABLE V_MONTO_NUEVO DECIMAL(18, 3);
BEGIN
  /* Nombre: PROC_SET_ACT_MONTO_TPAGO_FIN
     Descripcion: registra el resultado de Bancard de un item EN_PROCESO de la cola.
       Con P_ESTADO = 'ACTUALIZADO' (Bancard acepto) pasa LINKS_TPAGOS.MONTO al MONTO_NUEVO del
       item; con SIMULADO o con error no lo toca. No revalida la regla: Bancard ya respondio y
       el registro tiene que reflejarlo. Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-11-25 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (COALESCE(:P_ESTADO, '') NOT IN ('ACTUALIZADO', 'SIMULADO', 'ERROR_API', 'ERROR_COMUNICACION')) THEN
  BEGIN
    MENSAJE_ERROR = 'Estado de actualizacion invalido: ' || COALESCE(:P_ESTADO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  SELECT A.ESTADO, A.COD_LINK_TPAGO, A.MONTO_NUEVO
  FROM ACT_MONTOS_TPAGOS A
  WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO
  INTO :V_ESTADO, :V_COD_LINK, :V_MONTO_NUEVO;

  IF (:V_ESTADO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el item de actualizacion ' || COALESCE(:P_COD_ACT_MONTO_TPAGO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF (:V_ESTADO <> 'EN_PROCESO') THEN
  BEGIN
    MENSAJE_ERROR = 'El item no esta en proceso (estado ' || :V_ESTADO || ')';
    SUSPEND;
    EXIT;
  END

  UPDATE ACT_MONTOS_TPAGOS A
  SET A.ESTADO = :P_ESTADO,
      A.HTTP_STATUS = :P_HTTP_STATUS,
      A.RESPUESTA = :P_RESPUESTA,
      A.MENSAJE_ERROR = :P_MENSAJE_ERROR,
      A.FECHA_HORA_PROCESO = CURRENT_TIMESTAMP
  WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO;

  IF (:P_ESTADO = 'ACTUALIZADO') THEN
    UPDATE LINKS_TPAGOS L
    SET L.MONTO = :V_MONTO_NUEVO
    WHERE L.COD_LINK_TPAGO = :V_COD_LINK;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
