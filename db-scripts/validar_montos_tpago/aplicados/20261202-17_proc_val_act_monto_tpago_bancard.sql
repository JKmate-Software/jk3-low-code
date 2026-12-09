-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 8.3 | Base: desarrollo | Modo: manual | Aplicado: 2026-12-02 (verificado contra la base el 2026-12-08)
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 8.3 | Destino: DESARROLLO
   Script 17: PROC_VAL_ACT_MONTO_TPAGO (MODIFICA, misma firma). MONTO_ANTERIOR pasa a ser el monto
   REAL de Bancard (no LINKS_TPAGOS.MONTO), y se rechaza si esa consulta tiene mas de 2 horas
   (design.md D10). Requiere el script 16.
   Estado previo: rollback/17_proc_val_act_monto_tpago-rollback.sql
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_VAL_ACT_MONTO_TPAGO (
    P_COD_LINK_TPAGO INTEGER,
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    LINK_ALIAS VARCHAR(20),
    COD_CLIENTE INTEGER,
    MONTO_ANTERIOR DECIMAL(18, 3),
    MONTO_NUEVO DECIMAL(18, 3)
)
AS
DECLARE VARIABLE V_COD_LINK_VIG INTEGER;
DECLARE VARIABLE V_PERMITE SMALLINT;
DECLARE VARIABLE V_MOTIVO VARCHAR(200);
DECLARE VARIABLE V_MONTO_BANCARD DECIMAL(18, 3);
DECLARE VARIABLE V_FECHA_CONSULTA TIMESTAMP;
BEGIN
  /* Nombre: PROC_VAL_ACT_MONTO_TPAGO
     Descripcion: vuelve a calcular en el servidor si la suscripcion P_COD_LINK_TPAGO se puede
       actualizar con el importe del contrato P_COD_CONFIGURACION, sin confiar en montos de la
       pantalla (design.md D4/D5). Devuelve el alias a enviar a Bancard, el monto REAL que Bancard
       debita hoy (MONTO_ANTERIOR, ultima consulta a Bancard) y el importe del contrato (MONTO_NUEVO).
       Rechaza si la consulta a Bancard tiene mas de 2 horas: hay que volver a buscar.
       Contrato RESULTADO/MENSAJE_ERROR. No modifica datos.
     Ultima modificacion: 2026-12-02 - monto de referencia = Bancard real (design.md D10).
       Antes: 2026-11-24 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF ((:P_COD_LINK_TPAGO IS NULL) OR (:P_COD_CONFIGURACION IS NULL)) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan el link o el contrato a actualizar';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS S
                 WHERE S.COD_CONFIGURACION = :P_COD_CONFIGURACION)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el contrato ' || :P_COD_CONFIGURACION;
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM LINKS_TPAGOS L WHERE L.COD_LINK_TPAGO = :P_COD_LINK_TPAGO)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el link TPago ' || :P_COD_LINK_TPAGO;
    SUSPEND;
    EXIT;
  END

  SELECT X.COD_CLIENTE, X.COD_LINK_TPAGO, X.LINK_ALIAS, X.MONTO_BANCARD, X.IMPORTE_CONTRATO,
         X.PERMITE_ACTUALIZAR, X.MOTIVO_BLOQUEO, X.FECHA_CONSULTA_BANCARD
  FROM PRV_GET_CTX_MONTO_TPAGO(:P_COD_CONFIGURACION) X
  INTO :COD_CLIENTE, :V_COD_LINK_VIG, :LINK_ALIAS, :V_MONTO_BANCARD, :MONTO_NUEVO,
       :V_PERMITE, :V_MOTIVO, :V_FECHA_CONSULTA;

  MONTO_ANTERIOR = :V_MONTO_BANCARD;

  IF (COALESCE(:V_PERMITE, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = COALESCE(:V_MOTIVO, 'La suscripcion no se puede actualizar');
    SUSPEND;
    EXIT;
  END

  IF (:V_COD_LINK_VIG IS DISTINCT FROM :P_COD_LINK_TPAGO) THEN
  BEGIN
    MENSAJE_ERROR = 'El link indicado ya no es la suscripcion vigente del contrato (vigente: '
                 || COALESCE(:LINK_ALIAS, '-') || '). Vuelva a buscar';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:LINK_ALIAS, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'El link TPago no tiene alias: no se puede actualizar en Bancard';
    SUSPEND;
    EXIT;
  END

  IF (DATEDIFF(MINUTE, :V_FECHA_CONSULTA, CURRENT_TIMESTAMP) > 120) THEN
  BEGIN
    MENSAJE_ERROR = 'El monto de Bancard se consulto hace mas de 2 horas: vuelva a buscar para refrescarlo';
    SUSPEND;
    EXIT;
  END

  IF (:MONTO_ANTERIOR IS NOT DISTINCT FROM :MONTO_NUEVO) THEN
  BEGIN
    MENSAJE_ERROR = 'El monto de Bancard ya coincide con el contrato';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
