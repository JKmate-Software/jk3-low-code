-- Change: fl-modal-plan-venta-modelo | Task: 1.1 | Server: manual | Aplicado: 2026-10-21
-- Inverso (DROP): DROP PROCEDURE PROC_LIST_PLANES_COBERTURA;
-- Change: fl-modal-plan-venta-modelo | Task: 1.1
-- CREATE nuevo (sin objeto previo que respaldar) — no requiere rollback/.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_PLANES_COBERTURA (
    P_COD_COBERTURA INTEGER
)
RETURNS (
    COD_PLAN_VENTA_MODELO INTEGER,
    PLAN_VENTA_MODELO VARCHAR(100),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_PLANES_COBERTURA
    Descripcion: Lista todos los planes de venta modelo configurados para una
      cobertura (COBERTURA_PLAN_MODELO x PLANES_VENTAS_MODELOS), sin aplicar
      ningun criterio de seleccion. Usado para que el operador elija manualmente
      cuando CONSULTA_CO_TITULAR_FILTRTODOS detecta mas de un plan posible
      (ver openspec/changes/fl-modal-plan-venta-modelo).
    Ultima modificacion: 2026-10-21
  */

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (:P_COD_COBERTURA IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe indicar P_COD_COBERTURA.';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT CC.COD_PLAN_VENTA_MODELO, P.NOMBRE
    FROM COBERTURA_PLAN_MODELO CC
    INNER JOIN PLANES_VENTAS_MODELOS P ON P.COD_PLAN_VENTA_MODELO = CC.COD_PLAN_VENTA_MODELO
    WHERE CC.COD_COBERTURA = :P_COD_COBERTURA
    INTO :COD_PLAN_VENTA_MODELO, :PLAN_VENTA_MODELO
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
