-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 8.7 | Base: desarrollo | Modo: manual | Aplicado: 2026-12-02 (verificado contra la base el 2026-12-08)
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 8.7 | Destino: DESARROLLO
   Script 21: PROC_SET_MONTO_BANCARD_TPAGO (NUEVO, publico, lo invoca la funcion externa
   LINKS_TPAGOS con ACCION = "CONSULTAR_BANCARD" despues de cada consulta a Bancard).
   Guarda el resultado de la consulta de UN link (design.md D10). Requiere el script 15.

   Inverso:
     DROP PROCEDURE PROC_SET_MONTO_BANCARD_TPAGO;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_MONTO_BANCARD_TPAGO (
    P_COD_LINK_TPAGO INTEGER,
    P_MONTO_BANCARD DECIMAL(18, 3),
    P_ESTADO_CONSULTA VARCHAR(30),
    P_HTTP_STATUS INTEGER,
    P_MENSAJE_ERROR VARCHAR(500)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_LINK_ALIAS VARCHAR(20);
BEGIN
  /* Nombre: PROC_SET_MONTO_BANCARD_TPAGO
     Descripcion: guarda en BANCARD_MONTOS_TPAGOS el resultado de consultar a Bancard el monto de
       la suscripcion P_COD_LINK_TPAGO.
       - Con P_ESTADO_CONSULTA = 'OK' guarda P_MONTO_BANCARD (obligatorio, mayor o igual a 0).
       - Con NO_ENCONTRADO o con error, conserva el ultimo monto que se tenia (si habia) y deja
         el estado y el mensaje: la grilla muestra que no se pudo consultar.
       Una fila por link. No toca LINKS_TPAGOS: el monto del sistema es solo informativo.
       Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-12-02 - change dencinaodo-tpagos-validar-montos-contrato (design.md D10) */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (COALESCE(:P_ESTADO_CONSULTA, '') NOT IN ('OK', 'NO_ENCONTRADO', 'ERROR_API', 'ERROR_COMUNICACION')) THEN
  BEGIN
    MENSAJE_ERROR = 'Estado de consulta invalido: ' || COALESCE(:P_ESTADO_CONSULTA, '(vacio)');
    SUSPEND;
    EXIT;
  END

  SELECT TRIM(L.LINK_ALIAS)
  FROM LINKS_TPAGOS L
  WHERE L.COD_LINK_TPAGO = :P_COD_LINK_TPAGO
  INTO :V_LINK_ALIAS;

  IF (:V_LINK_ALIAS IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el link TPago ' || COALESCE(:P_COD_LINK_TPAGO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF ((:P_ESTADO_CONSULTA = 'OK') AND (COALESCE(:P_MONTO_BANCARD, -1) < 0)) THEN
  BEGIN
    MENSAJE_ERROR = 'La consulta OK requiere el monto de Bancard (mayor o igual a 0)';
    SUSPEND;
    EXIT;
  END

  UPDATE BANCARD_MONTOS_TPAGOS B
  SET B.MONTO_BANCARD = IIF(:P_ESTADO_CONSULTA = 'OK', :P_MONTO_BANCARD, B.MONTO_BANCARD),
      B.ESTADO_CONSULTA = :P_ESTADO_CONSULTA,
      B.HTTP_STATUS = :P_HTTP_STATUS,
      B.MENSAJE_ERROR = IIF(:P_ESTADO_CONSULTA = 'OK', NULL, LEFT(:P_MENSAJE_ERROR, 500)),
      B.FECHA_HORA_CONSULTA = CURRENT_TIMESTAMP
  WHERE B.COD_LINK_TPAGO = :P_COD_LINK_TPAGO;

  IF (ROW_COUNT = 0) THEN
    INSERT INTO BANCARD_MONTOS_TPAGOS (COD_LINK_TPAGO, LINK_ALIAS, MONTO_BANCARD, ESTADO_CONSULTA,
        HTTP_STATUS, MENSAJE_ERROR, FECHA_HORA_CONSULTA)
    VALUES (:P_COD_LINK_TPAGO, :V_LINK_ALIAS,
        IIF(:P_ESTADO_CONSULTA = 'OK', :P_MONTO_BANCARD, NULL), :P_ESTADO_CONSULTA, :P_HTTP_STATUS,
        IIF(:P_ESTADO_CONSULTA = 'OK', NULL, LEFT(:P_MENSAJE_ERROR, 500)), CURRENT_TIMESTAMP);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
