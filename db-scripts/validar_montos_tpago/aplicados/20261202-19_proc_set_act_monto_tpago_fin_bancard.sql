-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 8.5 | Base: desarrollo | Modo: manual | Aplicado: 2026-12-02 (verificado contra la base el 2026-12-08)
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 8.5 | Destino: DESARROLLO
   Script 19: PROC_SET_ACT_MONTO_TPAGO_FIN (MODIFICA, misma firma). Con ACTUALIZADO, ademas de
   LINKS_TPAGOS.MONTO, deja BANCARD_MONTOS_TPAGOS con el monto nuevo que Bancard acaba de confirmar
   (design.md D10), asi la grilla no vuelve a mostrar la diferencia. Requiere el script 15.
   Estado previo: rollback/19_proc_set_act_monto_tpago_fin-rollback.sql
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
DECLARE VARIABLE V_LINK_ALIAS VARCHAR(20);
BEGIN
  /* Nombre: PROC_SET_ACT_MONTO_TPAGO_FIN
     Descripcion: registra el resultado de Bancard de un item EN_PROCESO de la cola.
       Con P_ESTADO = 'ACTUALIZADO' (Bancard acepto) pasa LINKS_TPAGOS.MONTO y el monto guardado de
       Bancard (BANCARD_MONTOS_TPAGOS) al MONTO_NUEVO del item; con SIMULADO o con error no los toca.
       No revalida la regla: Bancard ya respondio y el registro tiene que reflejarlo.
       Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-12-02 - sincroniza tambien BANCARD_MONTOS_TPAGOS (design.md D10).
       Antes: 2026-11-25 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (COALESCE(:P_ESTADO, '') NOT IN ('ACTUALIZADO', 'SIMULADO', 'ERROR_API', 'ERROR_COMUNICACION')) THEN
  BEGIN
    MENSAJE_ERROR = 'Estado de actualizacion invalido: ' || COALESCE(:P_ESTADO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  SELECT A.ESTADO, A.COD_LINK_TPAGO, A.MONTO_NUEVO, A.LINK_ALIAS
  FROM ACT_MONTOS_TPAGOS A
  WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO
  INTO :V_ESTADO, :V_COD_LINK, :V_MONTO_NUEVO, :V_LINK_ALIAS;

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
  BEGIN
    UPDATE LINKS_TPAGOS L
    SET L.MONTO = :V_MONTO_NUEVO
    WHERE L.COD_LINK_TPAGO = :V_COD_LINK;

    UPDATE BANCARD_MONTOS_TPAGOS B
    SET B.MONTO_BANCARD = :V_MONTO_NUEVO,
        B.ESTADO_CONSULTA = 'OK',
        B.HTTP_STATUS = :P_HTTP_STATUS,
        B.MENSAJE_ERROR = NULL,
        B.FECHA_HORA_CONSULTA = CURRENT_TIMESTAMP
    WHERE B.COD_LINK_TPAGO = :V_COD_LINK;

    IF (ROW_COUNT = 0) THEN
      INSERT INTO BANCARD_MONTOS_TPAGOS (COD_LINK_TPAGO, LINK_ALIAS, MONTO_BANCARD, ESTADO_CONSULTA,
          HTTP_STATUS, MENSAJE_ERROR, FECHA_HORA_CONSULTA)
      VALUES (:V_COD_LINK, :V_LINK_ALIAS, :V_MONTO_NUEVO, 'OK', :P_HTTP_STATUS, NULL, CURRENT_TIMESTAMP);
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
