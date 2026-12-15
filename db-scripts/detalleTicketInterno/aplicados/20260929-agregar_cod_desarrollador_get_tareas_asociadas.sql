-- Change: ba-vincular-tareas-detalle-ticket-interno
-- Motivo: PROC_GET_TAREAS_ASOCIADAS (webservice ya linkeado a detalleTicketInterno) devuelve
-- RESPONSABLE (nombre del desarrollador) pero no su codigo (COD_DESARROLLADOR). El frontend
-- necesita el codigo para comparar contra el desarrollador logueado (codDesarrollador) y decidir
-- si mostrar el boton "Ver" solo en las tareas propias (no tiene sentido en tareas de otro
-- desarrollador, ya que /abm/misTareas?detalleT=<id> nunca la va a encontrar para el usuario
-- logueado).
-- Cambio aditivo: agrega una columna nueva al RETURNS, no modifica ninguna columna existente ni el
-- WHERE. Sin otros usos detectados (get_dependencies: usedBy vacio) al momento de escribir este
-- script (2026-09-29).

CREATE OR ALTER PROCEDURE PROC_GET_TAREAS_ASOCIADAS (
    P_COD_RECLAMO INTEGER
)
RETURNS (
    COD_ASIGNACION_JK3 INTEGER,
    NOMBRE VARCHAR(200),
    RESPONSABLE VARCHAR(100),
    ESTADO_ASIGNACION VARCHAR(35),
    HORAS_ESTIMADAS INTEGER,
    COLOR_PERFIL_JK VARCHAR(7),
    COD_DESARROLLADOR INTEGER
)
AS
BEGIN
  FOR
    SELECT
      A.COD_ASIGNACION_JK3,
      A.NOMBRE,
      D.NOMBRE,
      A.ESTADO_ASIGNACION,
      A.HORAS_ESTIMADAS,
      D.COLOR_PERFIL_JK,
      A.COD_DESARROLLADOR
    FROM ASIGNACION_JK3 A
    LEFT JOIN DESARROLLADORES D
      ON D.COD_DESARROLLADOR = A.COD_DESARROLLADOR
    WHERE A.NRO_TICKET = CAST(:P_COD_RECLAMO AS VARCHAR(20))
    ORDER BY A.COD_ASIGNACION_JK3
    INTO
      :COD_ASIGNACION_JK3,
      :NOMBRE,
      :RESPONSABLE,
      :ESTADO_ASIGNACION,
      :HORAS_ESTIMADAS,
      :COLOR_PERFIL_JK,
      :COD_DESARROLLADOR
  DO
    SUSPEND;
END
