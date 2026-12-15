-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.3 | Destino: DESARROLLO
   Script 03: PRV_GET_CTX_MONTO_TPAGO (NUEVO, privado).

   Unica implementacion de la regla de vinculo contrato <-> suscripcion TPago (design.md D1) y
   de cuando se puede actualizar el monto (D3). La usan PROC_LIST_DIF_MONTOS_TPAGO (script 04) y
   PROC_VAL_ACT_MONTO_TPAGO (script 05), para que el listado y la validacion no se desfasen.

   Inverso:
     DROP PROCEDURE PRV_GET_CTX_MONTO_TPAGO;   -- despues de borrar los scripts 04 y 05
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_CTX_MONTO_TPAGO (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    COD_CLIENTE INTEGER,
    NOMBRE VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    IMPORTE_CONTRATO DECIMAL(18, 3),
    CONTRATO_ACTIVO SMALLINT,
    COD_LINK_TPAGO INTEGER,
    LINK_ALIAS VARCHAR(20),
    MONTO_LINK DECIMAL(18, 3),
    CANT_LINKS_VIG INTEGER,
    CANT_CONTRATOS_ACT INTEGER,
    PERMITE_ACTUALIZAR SMALLINT,
    MOTIVO_BLOQUEO VARCHAR(200)
)
AS
BEGIN
  /* Nombre: PRV_GET_CTX_MONTO_TPAGO
     Descripcion: dado un contrato (CONFIG_CUOTAS_PERIODICAS), devuelve su importe, el cliente,
       la suscripcion TPago vigente mas reciente del documento del cliente y si se puede
       actualizar el monto de esa suscripcion con el importe del contrato.
       - Vinculo: LINKS_TPAGOS.NRO_DOCUMENTO = CLIENTES.NRO_DOCUMENTO (igual que TPAGO_EVENTO;
         LINKS_TPAGOS.CONTRATO esta vacio en ODONTOS).
       - Link vigente: PERIODICIDAD = 1, FECHA_SUSCRIPCION con valor y FECHA_FIN >= hoy. El mas
         reciente por FECHA_HORA_CREADO y COD_LINK_TPAGO.
       - Contrato activo: FECHA_BAJA nula y ESTADOS_DEUDAS.ACTIVA = 1 (criterio de TPAGO_EVENTO).
       - PERMITE_ACTUALIZAR = 1 solo con un unico link vigente, un unico contrato activo que sea
         este mismo, e importe mayor a 0. Si no, MOTIVO_BLOQUEO dice por que.
     Precondiciones: P_COD_CONFIGURACION existe en CONFIG_CUOTAS_PERIODICAS.
     Postcondiciones: devuelve una sola fila; no modifica datos. COD_LINK_TPAGO es NULL si el
       documento no tiene suscripcion vigente.
     Ultima modificacion: 2026-11-24 - change dencinaodo-tpagos-validar-montos-contrato */

  SELECT S.COD_CLIENTE, C.NOMBRE, C.NRO_DOCUMENTO, S.IMPORTE,
         IIF((S.FECHA_BAJA IS NULL) AND (COALESCE(E.ACTIVA, 0) = 1), 1, 0)
  FROM CONFIG_CUOTAS_PERIODICAS S
  INNER JOIN CLIENTES C ON C.COD_CLIENTE = S.COD_CLIENTE
  LEFT JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = S.COD_ESTADO_DEUDA
  WHERE S.COD_CONFIGURACION = :P_COD_CONFIGURACION
  INTO :COD_CLIENTE, :NOMBRE, :NRO_DOCUMENTO, :IMPORTE_CONTRATO, :CONTRATO_ACTIVO;

  /* Suscripcion vigente mas reciente del documento */
  COD_LINK_TPAGO = NULL;
  LINK_ALIAS = NULL;
  MONTO_LINK = NULL;
  SELECT FIRST 1 L.COD_LINK_TPAGO, TRIM(L.LINK_ALIAS), L.MONTO
  FROM LINKS_TPAGOS L
  WHERE L.NRO_DOCUMENTO = :NRO_DOCUMENTO
    AND L.PERIODICIDAD = 1
    AND L.FECHA_SUSCRIPCION IS NOT NULL
    AND L.FECHA_FIN >= CURRENT_DATE
  ORDER BY L.FECHA_HORA_CREADO DESC, L.COD_LINK_TPAGO DESC
  INTO :COD_LINK_TPAGO, :LINK_ALIAS, :MONTO_LINK;

  SELECT COUNT(*)
  FROM LINKS_TPAGOS L
  WHERE L.NRO_DOCUMENTO = :NRO_DOCUMENTO
    AND L.PERIODICIDAD = 1
    AND L.FECHA_SUSCRIPCION IS NOT NULL
    AND L.FECHA_FIN >= CURRENT_DATE
  INTO :CANT_LINKS_VIG;

  SELECT COUNT(*)
  FROM CONFIG_CUOTAS_PERIODICAS F
  INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = F.COD_ESTADO_DEUDA AND E.ACTIVA = 1
  WHERE F.COD_CLIENTE = :COD_CLIENTE
    AND F.FECHA_BAJA IS NULL
  INTO :CANT_CONTRATOS_ACT;

  /* Regla de actualizacion (design.md D3). El orden define el motivo que se muestra. */
  PERMITE_ACTUALIZAR = 0;
  MOTIVO_BLOQUEO = NULL;

  IF (:CANT_LINKS_VIG = 0) THEN
    MOTIVO_BLOQUEO = 'El cliente no tiene una suscripcion TPago vigente';
  ELSE IF (:CANT_LINKS_VIG > 1) THEN
    MOTIVO_BLOQUEO = 'El cliente tiene ' || :CANT_LINKS_VIG
                  || ' suscripciones TPago vigentes: no se sabe cual corregir';
  ELSE IF (:CANT_CONTRATOS_ACT = 0) THEN
    MOTIVO_BLOQUEO = 'El cliente no tiene un contrato activo';
  ELSE IF (:CANT_CONTRATOS_ACT > 1) THEN
    MOTIVO_BLOQUEO = 'El cliente tiene ' || :CANT_CONTRATOS_ACT
                  || ' contratos activos: no se sabe cual cobra la suscripcion';
  ELSE IF (:CONTRATO_ACTIVO = 0) THEN
    MOTIVO_BLOQUEO = 'El contrato no esta activo (el cliente tiene otro contrato activo)';
  ELSE IF (COALESCE(:IMPORTE_CONTRATO, 0) <= 0) THEN
    MOTIVO_BLOQUEO = 'El contrato no tiene un importe mayor a 0';
  ELSE
    PERMITE_ACTUALIZAR = 1;

  SUSPEND;
END^

SET TERM ; ^
