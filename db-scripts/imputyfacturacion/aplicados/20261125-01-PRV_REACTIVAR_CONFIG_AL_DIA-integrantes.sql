-- Change: dm-ticket-69531-reactivar-integrantes | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Change: dm-ticket-69531-reactivar-integrantes (Ticket JKmate #69531) | Task 1.2
-- Modifica PRV_REACTIVAR_CONFIG_AL_DIA (misma firma): al reactivar la solicitud, reactiva tambien los integrantes
-- (CONFIG_CUOTA_PER_CLIENTES) cuya FECHA_SALIDA coincide con la FECHA_BAJA de la solicitud.
-- Base: aplicados/20261119-02-PRV_REACTIVAR_CONFIG_AL_DIA.sql (HASH DESARROLLO 622283833563063812).
-- Rollback: rollback/<fecha>-01-PRV_REACTIVAR_CONFIG_AL_DIA-integrantes-rollback.sql (task 1.1).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_REACTIVAR_CONFIG_AL_DIA (
    P_COD_CONFIGURACION INTEGER,
    P_FECHA DATE
)
AS
/*
  Nombre: PRV_REACTIVAR_CONFIG_AL_DIA
  Descripcion: si la configuracion de cuotas periodicas esta en un estado de baja reactivable (macro ESTREACORI),
    el tipo de vencimiento de su contrato tiene REACTIVA_AL_DIA = 1 y no le quedan cuotas vencidas impagas a
    P_FECHA, la pasa al estado de la macro ESTREACDES y limpia FECHA_BAJA y COD_USUARIO_BAJA. Tambien reactiva a los
    integrantes que salieron con la baja (FECHA_SALIDA = FECHA_BAJA de la configuracion, mismo criterio que
    PROC_SET_REACTIVACION_MASIVA). Si alguna condicion no se cumple, sale sin modificar nada.
  Precondiciones: se llama desde PROC_PROCESAR_PAGOS_YF con RESULTADO = 1, en la misma transaccion del cobro, una
    vez por configuracion cobrada; P_FECHA es la fecha de la corrida.
  Postcondiciones: a lo sumo una fila de CONFIG_CUOTAS_PERIODICAS modificada (COD_ESTADO_DEUDA, FECHA_BAJA,
    COD_USUARIO_BAJA) y, en ese caso, las filas de CONFIG_CUOTA_PER_CLIENTES de esa configuracion con
    CAST(FECHA_SALIDA AS DATE) = FECHA_BAJA anterior quedan con FECHA_SALIDA, COD_MOTIVO_SALIDA, COD_USUARIO_BAJA y
    FECHA_HORA_BAJA en NULL. No toca CONTRATOS_SS, cuotas, protegidos ni MENSAJES_CLIENTES.
  Ultima modificacion: 2026-11-25 - change dm-ticket-69531-reactivar-integrantes (ticket 69531).
*/
DECLARE VARIABLE V_ESTADOS_ORIGEN VARCHAR(200);
DECLARE VARIABLE V_ESTADO_DESTINO INTEGER;
DECLARE VARIABLE V_ESTADO_ACTUAL INTEGER;
DECLARE VARIABLE V_REACTIVA SMALLINT;
DECLARE VARIABLE V_FECHA_BAJA DATE;
BEGIN
  IF (:P_COD_CONFIGURACION IS NULL OR :P_FECHA IS NULL) THEN
    EXIT;

  SELECT REPLACE(TRIM(G.VALOR_CARACTER), ' ', '')
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACORI'
  INTO :V_ESTADOS_ORIGEN;

  IF (COALESCE(:V_ESTADOS_ORIGEN, '') = '') THEN
    EXIT;

  SELECT CAST(G.VALOR_NUMERICO AS INTEGER)
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACDES'
  INTO :V_ESTADO_DESTINO;

  IF (NOT EXISTS (SELECT 1 FROM ESTADOS_DEUDAS E
                  WHERE E.COD_ESTADO_DEUDA = :V_ESTADO_DESTINO AND E.ACTIVA = 1)) THEN
    EXIT;

  SELECT C.COD_ESTADO_DEUDA, COALESCE(T.REACTIVA_AL_DIA, 0), C.FECHA_BAJA
  FROM CONFIG_CUOTAS_PERIODICAS C
  LEFT JOIN CONTRATOS_SS S ON S.COD_CONTRATO_SS = C.COD_CONTRATO_SS
  LEFT JOIN TIPOS_VENCIMIENTOS T ON T.COD_TIPO_VENCIMIENTO = S.COD_TIPO_VENCIMIENTO
  WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION
  INTO :V_ESTADO_ACTUAL, :V_REACTIVA, :V_FECHA_BAJA;

  IF (:V_ESTADO_ACTUAL IS NULL OR :V_REACTIVA IS DISTINCT FROM 1) THEN
    EXIT;

  IF (NOT (',' || :V_ESTADOS_ORIGEN || ',' CONTAINING ',' || :V_ESTADO_ACTUAL || ',')) THEN
    EXIT;

  -- Al dia: ninguna cuota vencida a P_FECHA sin pagar ni rendir (un pago parcial deja un pago pendiente).
  -- Las que vencen antes de SUSPENDIDO_HASTA no se cobran en el formulario y no cuentan.
  IF (EXISTS (SELECT 1
              FROM CUOTAS_PERIODICAS Q
              INNER JOIN CONFIG_CUOTAS_PERIODICAS C ON C.COD_CONFIGURACION = Q.COD_CONFIGURACION
              WHERE Q.COD_CONFIGURACION = :P_COD_CONFIGURACION
                AND Q.FECHA_VENCIMIENTO <= :P_FECHA
                AND Q.FECHA_PAGO IS NULL
                AND Q.FECHA_RENDICION IS NULL
                AND Q.ANULADO <> 1
                AND (C.SUSPENDIDO_HASTA IS NULL OR Q.FECHA_VENCIMIENTO >= C.SUSPENDIDO_HASTA))) THEN
    EXIT;

  -- Integrantes que salieron con la baja (FECHA_BAJA leida antes de limpiarla). Si es NULL, no se toca ninguno.
  UPDATE CONFIG_CUOTA_PER_CLIENTES I
  SET I.FECHA_SALIDA = NULL,
      I.COD_MOTIVO_SALIDA = NULL,
      I.COD_USUARIO_BAJA = NULL,
      I.FECHA_HORA_BAJA = NULL
  WHERE I.COD_CONFIGURACION = :P_COD_CONFIGURACION
    AND CAST(I.FECHA_SALIDA AS DATE) = :V_FECHA_BAJA;

  UPDATE CONFIG_CUOTAS_PERIODICAS C
  SET C.COD_ESTADO_DEUDA = :V_ESTADO_DESTINO,
      C.FECHA_BAJA = NULL,
      C.COD_USUARIO_BAJA = NULL
  WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION;
END^

SET TERM ; ^
