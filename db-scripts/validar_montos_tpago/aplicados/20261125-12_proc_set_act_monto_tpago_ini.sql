-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.11 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.11 | Destino: DESARROLLO
   Script 12: PROC_SET_ACT_MONTO_TPAGO_INI (NUEVO, publico, lo invoca LINKS_TPAGOS antes de
   llamar a Bancard por cada item de la cola). Toma el item (EN_PROCESO) y lo revalida
   (design.md D9). Requiere los scripts 05 y 08.

   Inverso:
     DROP PROCEDURE PROC_SET_ACT_MONTO_TPAGO_INI;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_ACT_MONTO_TPAGO_INI (
    P_COD_ACT_MONTO_TPAGO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    FINALIZADO SMALLINT,
    LINK_ALIAS VARCHAR(20),
    MONTO_ANTERIOR DECIMAL(18, 3),
    MONTO_NUEVO DECIMAL(18, 3),
    COD_LINK_TPAGO INTEGER,
    COD_CONFIGURACION INTEGER
)
AS
DECLARE VARIABLE V_ESTADO VARCHAR(30);
DECLARE VARIABLE V_FECHA_PROCESO TIMESTAMP;
DECLARE VARIABLE V_VAL_RESULTADO SMALLINT;
DECLARE VARIABLE V_VAL_MENSAJE VARCHAR(500);
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
BEGIN
  /* Nombre: PROC_SET_ACT_MONTO_TPAGO_INI
     Descripcion: toma un item de la cola para mandarlo a Bancard.
       - Solo toma items PENDIENTE, o EN_PROCESO tomados hace mas de 10 minutos. El UPDATE se
         condiciona al estado leido, asi dos procesos simultaneos no toman el mismo item.
       - Revalida con PROC_VAL_ACT_MONTO_TPAGO: si ya no se puede actualizar (el contrato o el
         link cambiaron desde que se encolo), cierra el item como NO_VALIDO y devuelve
         FINALIZADO = 1, sin llamar a Bancard.
       - Si pasa, lo deja EN_PROCESO con el alias y los montos recalculados y devuelve
         RESULTADO = 1 con los datos para el PUT.
       Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-11-25 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  FINALIZADO = 0;

  SELECT A.ESTADO, A.FECHA_HORA_PROCESO, A.COD_LINK_TPAGO, A.COD_CONFIGURACION
  FROM ACT_MONTOS_TPAGOS A
  WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO
  INTO :V_ESTADO, :V_FECHA_PROCESO, :COD_LINK_TPAGO, :COD_CONFIGURACION;

  IF (:V_ESTADO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el item de actualizacion ' || COALESCE(:P_COD_ACT_MONTO_TPAGO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF (NOT ((:V_ESTADO = 'PENDIENTE')
           OR ((:V_ESTADO = 'EN_PROCESO')
               AND (COALESCE(:V_FECHA_PROCESO, CURRENT_TIMESTAMP) < DATEADD(-10 MINUTE TO CURRENT_TIMESTAMP))))) THEN
  BEGIN
    MENSAJE_ERROR = 'El item ya no esta pendiente (estado ' || :V_ESTADO || ')';
    SUSPEND;
    EXIT;
  END

  /* Revalidacion: el contrato o el link pudieron cambiar desde que se encolo */
  SELECT V.RESULTADO, V.MENSAJE_ERROR, V.LINK_ALIAS, V.COD_CLIENTE, V.MONTO_ANTERIOR, V.MONTO_NUEVO
  FROM PROC_VAL_ACT_MONTO_TPAGO(:COD_LINK_TPAGO, :COD_CONFIGURACION) V
  INTO :V_VAL_RESULTADO, :V_VAL_MENSAJE, :LINK_ALIAS, :V_COD_CLIENTE, :MONTO_ANTERIOR, :MONTO_NUEVO;

  IF (COALESCE(:V_VAL_RESULTADO, 0) <> 1) THEN
  BEGIN
    UPDATE ACT_MONTOS_TPAGOS A
    SET A.ESTADO = 'NO_VALIDO',
        A.MENSAJE_ERROR = LEFT(COALESCE(:V_VAL_MENSAJE, 'La suscripcion no se puede actualizar'), 500),
        A.FECHA_HORA_PROCESO = CURRENT_TIMESTAMP
    WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO
      AND A.ESTADO = :V_ESTADO;
    FINALIZADO = IIF(ROW_COUNT = 1, 1, 0);
    MENSAJE_ERROR = COALESCE(:V_VAL_MENSAJE, 'La suscripcion no se puede actualizar');
    SUSPEND;
    EXIT;
  END

  UPDATE ACT_MONTOS_TPAGOS A
  SET A.ESTADO = 'EN_PROCESO',
      A.LINK_ALIAS = :LINK_ALIAS,
      A.MONTO_ANTERIOR = :MONTO_ANTERIOR,
      A.MONTO_NUEVO = :MONTO_NUEVO,
      A.FECHA_HORA_PROCESO = CURRENT_TIMESTAMP
  WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO
    AND A.ESTADO = :V_ESTADO;

  IF (ROW_COUNT <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'Otro proceso tomo el item primero';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
