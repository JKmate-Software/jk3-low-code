-- Rollback preventivo | Change: flcd-asociar-factura-ticket-interno | Task: 1.2
-- Estado de PROC_GET_USUARIOS_PRESUPUESTAN previo al ALTER de la task 1.3, extraído con extract_ddl
-- el 2026-10-23. Para revertir: ejecutar este CREATE OR ALTER tal cual.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_USUARIOS_PRESUPUESTAN
RETURNS (
    COD_USUARIO INTEGER,
    ALIAS VARCHAR(50)
)
AS
BEGIN
  FOR
    SELECT COD_USUARIO, ALIAS
    FROM USUARIOS
    WHERE PUEDE_PRESUPUESTAR = 1
      AND (FECHA_BAJA IS NULL OR FECHA_BAJA >= 'TODAY')
    ORDER BY ALIAS
    INTO :COD_USUARIO, :ALIAS
  DO
    SUSPEND;
END
^

SET TERM ; ^
