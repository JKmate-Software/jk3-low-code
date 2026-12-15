-- Change: flc-estados-accionables-tickets | Task: 3.2 | Server: manual | Aplicado: 2026-10-20
-- Modifica PROC_CERRAR_TICKET_PORTAL (riesgo MEDIO, confirmado con JKMT_DONDE_SE_USA: lo invoca
-- el botón "Finalizar ticket" de abm/detalleTicketInterno) para que, tras sus validaciones
-- existentes (motivo, ticket existe, operador DE_CREAR=1, ticket no cerrado), delegue el cierre en
-- sí en PRV_CERRAR_RECLAMO (alta-prv-cerrar-reclamo.sql, debe correr antes que este script).
-- Firma y campos de salida (OK, ERROR_MSG, COD_MENSAJE_CLIENTE) idénticos a los actuales.
-- Comportamiento que se deja de repetir acá (ahora vive en PRV_CERRAR_RECLAMO, sin los mensajes de
-- error de macro no configurada: PRV_* no valida, confía en que ya están dadas de alta por el
-- grupo de scripts de la tarea 2): la resolución de TICKCIERRE/CATMENTICK, el insert del hito y el
-- UPDATE EVENTOS.
-- DESTRUCTIVO sobre un objeto existente -> rollback en
-- db-scripts/dashboardTicketsInterno/rollback/20261020-modificar-proc-cerrar-ticket-portal-rollback.sql
-- (DDL real tal cual estaba, extraído antes de este cambio).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_CERRAR_TICKET_PORTAL (
    P_COD_RECLAMO INTEGER,
    P_COD_USUARIO INTEGER,
    P_MOTIVO BLOB SUB_TYPE TEXT
)
RETURNS (
    OK SMALLINT,
    ERROR_MSG VARCHAR(300),
    COD_MENSAJE_CLIENTE INTEGER
)
AS
-- Nombre: PROC_CERRAR_TICKET_PORTAL
-- Descripción: cierre de un ticket/reclamo operador-only (botón "Finalizar ticket" de
--   abm/detalleTicketInterno). Valida motivo/ticket/operador/que no esté ya cerrado, y delega el
--   cierre en sí (decidir resultado normal vs A FACTURAR, insertar hito, marcar eventos) en
--   PRV_CERRAR_RECLAMO.
-- Última modificación: 2026-10-20
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
DECLARE VARIABLE V_DE_CREAR SMALLINT;
DECLARE VARIABLE V_COD_RESULTADO_ACTUAL INTEGER;
DECLARE VARIABLE V_FINALIZADO SMALLINT;
DECLARE VARIABLE V_CERRADO SMALLINT;
DECLARE VARIABLE V_ARCHIVADO SMALLINT;
BEGIN
  OK = 0;
  ERROR_MSG = NULL;
  COD_MENSAJE_CLIENTE = NULL;

  IF (:P_MOTIVO IS NULL) THEN
  BEGIN
    ERROR_MSG = 'Debe indicar un motivo de cierre.';
    SUSPEND;
    EXIT;
  END

  SELECT R.COD_CLIENTE
  FROM RECLAMOS R
  WHERE R.COD_RECLAMO = :P_COD_RECLAMO
  INTO :V_COD_CLIENTE;

  IF (V_COD_CLIENTE IS NULL) THEN
  BEGIN
    ERROR_MSG = 'No existe el ticket indicado.';
    SUSPEND;
    EXIT;
  END

  SELECT U.DE_CREAR
  FROM USUARIOS U
  WHERE U.COD_USUARIO = :P_COD_USUARIO
  INTO :V_DE_CREAR;

  IF (COALESCE(:V_DE_CREAR, 0) = 0) THEN
  BEGIN
    ERROR_MSG = 'Solo un operador puede cerrar el ticket.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1
    D.COD_RESULTADO_RECLAMO,
    ER.FINALIZADO,
    RR.CERRADO,
    RR.ARCHIVADO
  FROM DET_RECLAMOS_CLIENTES D
  JOIN RESULTADOS_RECLAMOS RR
    ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER
    ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE D.COD_RECLAMO = :P_COD_RECLAMO
    AND NOT EXISTS (
      SELECT 1
      FROM DET_RECLAMOS_CLIENTES D2
      WHERE D2.COD_RECLAMO = D.COD_RECLAMO
        AND (
             D2.FECHA_ORDEN > D.FECHA_ORDEN
          OR (
               D2.FECHA_ORDEN = D.FECHA_ORDEN
           AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE
             )
            )
    )
  INTO :V_COD_RESULTADO_ACTUAL,
       :V_FINALIZADO,
       :V_CERRADO,
       :V_ARCHIVADO;

  IF (V_COD_RESULTADO_ACTUAL IS NULL) THEN
  BEGIN
    ERROR_MSG = 'El ticket no tiene un resultado actual.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:V_FINALIZADO, 0) = 1 OR COALESCE(:V_CERRADO, 0) = 1 OR COALESCE(:V_ARCHIVADO, 0) = 1) THEN
  BEGIN
    ERROR_MSG = 'El ticket ya esta cerrado.';
    SUSPEND;
    EXIT;
  END

  SELECT COD_MENSAJE_CLIENTE
  FROM PRV_CERRAR_RECLAMO(:P_COD_RECLAMO, :P_COD_USUARIO, :P_MOTIVO)
  INTO :COD_MENSAJE_CLIENTE;

  OK = 1;
  SUSPEND;
END
^

SET TERM ; ^
