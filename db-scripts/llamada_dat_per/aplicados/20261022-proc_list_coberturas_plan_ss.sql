-- Change: fl-modal-cobertura-prevision | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-22
-- Inverso (DROP): DROP PROCEDURE PROC_LIST_COBERTURAS_PLAN_SS;
-- CREATE nuevo (sin objeto previo que respaldar) — no requiere rollback/.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_COBERTURAS_PLAN_SS (
    P_COD_PLAN_SERVICIO_SOCIAL INTEGER
)
RETURNS (
    COD_COBERTURA INTEGER,
    DESCRIPCION VARCHAR(50),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_COBERTURAS_PLAN_SS
    Descripcion: Lista todas las coberturas configuradas para un plan de
      servicio social (PLAN_SERV_SOC_COBERTURAS x COBERTURA), sin aplicar
      ningun criterio de seleccion. Usado para que el operador elija
      manualmente cuando CONSULTA_CO_TITULAR_FILTRTODOS detecta mas de una
      cobertura posible (ver openspec/changes/fl-modal-cobertura-prevision).
    Ultima modificacion: 2026-10-22
  */

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (:P_COD_PLAN_SERVICIO_SOCIAL IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe indicar P_COD_PLAN_SERVICIO_SOCIAL.';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT PC.COD_COBERTURA, C.DESCRIPCION
    FROM PLAN_SERV_SOC_COBERTURAS PC
    INNER JOIN COBERTURA C ON C.COD_COBERTURA = PC.COD_COBERTURA
    WHERE PC.COD_PLAN_SERVICIO_SOCIAL = :P_COD_PLAN_SERVICIO_SOCIAL
    INTO :COD_COBERTURA, :DESCRIPCION
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
