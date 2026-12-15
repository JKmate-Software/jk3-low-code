/*
Nombre: PROC_GET_BACKLOG_DASH_X_DES
Descripción: Dos correcciones al panel "Sus tareas del backlog" (change OpenSpec
             ba-dashboard-detalle-desarrollador-stat-cards, Tarea JKmate #6875), confirmadas en
             vivo con el desarrollador:

             1) La versión original excluía las asignaciones con NRO_TICKET IS NOT NULL asumiendo
                que eran "tipo atención" (interpretación de la frase de ejemplo "las de atención
                no se cuentan", que en realidad nunca fue un filtro funcional real -- era solo
                texto de ejemplo, ver design.md Non-Goals). El desarrollador confirmó que esto
                estaba mal: para COD_DESARROLLADOR=170421 hay 4 asignaciones reales en
                ESTADO_ASIGNACION='INICIADA' (2 con NRO_TICKET='74822', 2 sin ticket), y las 4
                deben contar como backlog -- una tarea de backlog sigue siéndolo aunque esté
                ligada a un ticket. Se quita el filtro `NRO_TICKET IS NULL`.

             2) Se agrega TOTAL_TAREAS: cantidad total de asignaciones del desarrollador como
                responsable, sin contar FINALIZADA ni FINALIZA DESARROLLO (a pedido del
                desarrollador, para reemplazar el "10" hardcodeado del texto auxiliar del panel
                por un valor real). No se excluye ARCHIVADO explícitamente -- el desarrollador
                pidió excluir puntualmente FINALIZADA/FINALIZA DESARROLLO, nada más.
Última modificación: 2026-11-19 -- corrige el filtro de NRO_TICKET y agrega TOTAL_TAREAS (change
             OpenSpec ba-dashboard-detalle-desarrollador-stat-cards, Tarea JKmate #6875).
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_BACKLOG_DASH_X_DES (
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    PENDIENTE_POR_INICIAR INTEGER,
    INICIADO INTEGER,
    REABIERTA INTEGER,
    TOTAL_TAREAS INTEGER
)
AS
DECLARE VARIABLE V_COD_DESARROLLADOR INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  PENDIENTE_POR_INICIAR = 0;
  INICIADO = 0;
  REABIERTA = 0;
  TOTAL_TAREAS = 0;

  IF (P_COD_USUARIO IS NULL OR NOT EXISTS (
        SELECT 1 FROM USUARIOS WHERE COD_USUARIO = :P_COD_USUARIO
      )) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Usuario no encontrado';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 U.COD_DESARROLLADOR
  FROM USUARIOS U
  WHERE U.COD_USUARIO = :P_COD_USUARIO
  INTO :V_COD_DESARROLLADOR;

  -- Backlog = todas las asignaciones del desarrollador como responsable en uno de los 3 estados
  -- que este panel muestra, tengan o no ticket asociado.
  SELECT
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'POR INICIAR' THEN 1 END),
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'INICIADA' THEN 1 END),
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'REABIERTO' THEN 1 END),
    COUNT(CASE WHEN A.ESTADO_ASIGNACION NOT IN ('FINALIZADA', 'FINALIZA DESARROLLO') THEN 1 END)
  FROM ASIGNACION_JK3 A
  WHERE A.COD_DESARROLLADOR_RESP = :V_COD_DESARROLLADOR
  INTO :PENDIENTE_POR_INICIAR, :INICIADO, :REABIERTA, :TOTAL_TAREAS;

  PENDIENTE_POR_INICIAR = COALESCE(PENDIENTE_POR_INICIAR, 0);
  INICIADO = COALESCE(INICIADO, 0);
  REABIERTA = COALESCE(REABIERTA, 0);
  TOTAL_TAREAS = COALESCE(TOTAL_TAREAS, 0);

  SUSPEND;
END^

SET TERM ; ^
