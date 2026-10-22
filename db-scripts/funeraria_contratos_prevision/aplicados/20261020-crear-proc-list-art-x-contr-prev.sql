-- Change OpenSpec: fl-separar-contratos-prevision-prenecesidad (Tarea JKmate #6398)
-- Nombre: PROC_LIST_ART_X_CONTR_PREV
-- Descripcion: Lista los articulos del servicio sepelio (SERVICIO_SEPELIO_ARTICULOS join ARTICULOS)
--   cubiertos por una configuracion de prevision puntual (COD_CONFIGURACION), para la accion "Ver
--   detalle" del formulario nuevo funeraria_contratos_prevision. No reusa PROC_GET_SERV_SEP_ART_SC:
--   ese procedure filtra WHERE COD_COBERTURA IS NULL, y verificado con datos reales (servicio 60644,
--   configuracion 634671) las filas cubiertas por prevision tienen COD_COBERTURA no nulo (1135) --
--   ese filtro las excluiria todas. Ver design.md (Context/Decisions) del change.
-- Ultima modificacion: 2026-10-20 (creacion, Tarea JKmate #6398)

CREATE OR ALTER PROCEDURE PROC_LIST_ART_X_CONTR_PREV (
    COD_SERVICIO_SEPELIO INTEGER,
    COD_CONFIGURACION INTEGER
)
RETURNS (
    COD_ARTICULO VARCHAR(50),
    DESCRIPCION VARCHAR(100),
    CANTIDAD NUMERIC(13, 3),
    MONTO NUMERIC(13, 3)
)
AS
BEGIN
  FOR
    SELECT
      SSA.COD_ARTICULO,
      A.DESCRIPCION,
      SSA.CANTIDAD,
      SSA.MONTO
    FROM SERVICIO_SEPELIO_ARTICULOS SSA
    JOIN ARTICULOS A ON A.COD_ARTICULO = SSA.COD_ARTICULO
    WHERE SSA.COD_SERVICIO_SEPELIO = :COD_SERVICIO_SEPELIO
      AND SSA.COD_CONFIGURACION = :COD_CONFIGURACION
      AND SSA.ANULADO = 0
    INTO :COD_ARTICULO, :DESCRIPCION, :CANTIDAD, :MONTO
  DO
    SUSPEND;
END
