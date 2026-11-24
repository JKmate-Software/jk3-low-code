-- Change: dm-ticket-72372-usuario-audito-autorizar-agregados | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
-- Change: dm-ticket-72372-usuario-audito-autorizar-agregados | Task: 1.1 | Ticket JKmate #72372
-- Crea PROC_SET_AUDITOR_CONFIG: registra en CONFIG_CUOTAS_PERIODICAS el usuario que audito
-- (autorizo) el contrato y la fecha/hora. Lo invoca el formulario "Autorizar Agregados"
-- (abm/AutorizarVentaTemporal) despues de configVentaPreConfig.
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_SET_AUDITOR_CONFIG;
-- (antes, quitar el webservice PROC_SET_AUDITOR_CONFIG y su link al formulario 100841144)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_AUDITOR_CONFIG (
    P_COD_CONFIGURACION INTEGER,
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_SET_AUDITOR_CONFIG
  Descripcion: Registra el usuario auditor y la fecha/hora de auditoria de una configuracion de
               cuotas periodicas (COD_USUARIO_AUDITO / FECHA_HORA_AUDITO). Devuelve RESULTADO 1/0
               y MENSAJE_ERROR.
  Ultima modificacion: 2026-11-24 - creacion (Ticket JKmate #72372)
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (:P_COD_CONFIGURACION IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar la configuracion (contrato) auditada.';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar el usuario que audito el contrato.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS C
                 WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la configuracion ' || :P_COD_CONFIGURACION || '.';
    SUSPEND;
    EXIT;
  END

  UPDATE CONFIG_CUOTAS_PERIODICAS C SET
    C.COD_USUARIO_AUDITO = :P_COD_USUARIO,
    C.FECHA_HORA_AUDITO = CURRENT_TIMESTAMP
  WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
