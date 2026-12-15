/*
Nombre: PROC_GET_BACKLOG_DASH_X_DES
Descripción: Conteo de tareas del backlog del desarrollador seleccionado, por estado, para el
             panel "Sus tareas del backlog" de abm/dashboardDetallexDesarrollador (Tarea JKmate
             #6875 / change OpenSpec ba-dashboard-detalle-desarrollador-stat-cards).

             Criterios confirmados antes de escribir este script (no estaban en el alcance
             original, se confirmaron revisando el esquema real y con el desarrollador):
             - Parámetro de entrada P_COD_USUARIO (no P_COD_DESARROLLADOR), siguiendo el mismo
               patrón ya establecido en PROC_GET_RESUMEN_DASH_X_DES/PROC_GET_TICK_RESP_DASH_X_DES
               de este mismo formulario (COMBO_DESARROLLADOR y el resto del sistema operan en el
               dominio COD_USUARIO); se resuelve COD_DESARROLLADOR internamente vía
               USUARIOS.COD_DESARROLLADOR solo para filtrar ASIGNACION_JK3.
             - "Tipo atención" a excluir (texto auxiliar de ejemplo "las de atención no se
               cuentan"): NO es una categoría de TIPO_ASIGNACION_JK3 -- esa tabla no tiene ninguna
               fila "Atención" (solo Desarrollo/Análisis I+D/Sql/Test/Implementación/UX-UI/
               DEFECTO), y los NRO_TICKET no nulos se reparten entre varios de esos tipos (no
               correlacionan con uno solo). El criterio real, consistente con
               PROC_GET_TICK_RESP_DASH_X_DES (que ya cubre por separado las asignaciones ligadas a
               un ticket) y con la distinción COD_RECLAMO/COD_ASIGNACION_JK3 de
               PROC_LIST_HORAS_AGENDA_SEM, es ASIGNACION_JK3.NRO_TICKET IS NOT NULL = asignación de
               atención a un ticket (se excluye); backlog = NRO_TICKET IS NULL.
             - "Responsable, no actual": se filtra por COD_DESARROLLADOR_RESP (no
               COD_DESARROLLADOR_ACTUAL/COD_DESARROLLADOR), mismo criterio ya corregido en
               misTareas (ver memoria de proyecto sobre el bug de responsable invertido).
             - Estados contados: POR INICIAR / INICIADA / REABIERTO. El valor real de
               ESTADO_ASIGNACION en este sistema es 'REABIERTO' (confirmado contra
               GET_ASIGNACION_DESARROLLADORES y ESTILOS_ESTADO en plantilla.js, que usan
               'REABIERTO', no 'REABIERTA'); el texto "Reabierta" del frontend es solo la etiqueta
               de la stat-card, hardcodeada, no tiene por qué coincidir gramaticalmente con el
               valor real de la columna. Se excluyen explícitamente los estados cerrados
               (FINALIZADA, FINALIZA DESARROLLO, ARCHIVADO) por no formar parte de "POR INICIAR /
               INICIADA / REABIERTO".
             - Devuelve 0 (no NULL) cuando no hay asignaciones en un estado dado, igual que el
               resto de los _DASH_X_DES existentes; el "-" del frontend se aplica solo mientras el
               webservice todavía no respondió, nunca como traducción de un 0 real.
Última modificación: 2026-11-19 -- alta inicial (change OpenSpec
             ba-dashboard-detalle-desarrollador-stat-cards, Tarea JKmate #6875).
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
    REABIERTA INTEGER
)
AS
DECLARE VARIABLE V_COD_DESARROLLADOR INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  PENDIENTE_POR_INICIAR = 0;
  INICIADO = 0;
  REABIERTA = 0;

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

  -- Backlog = asignaciones sin ticket (NRO_TICKET IS NULL) del desarrollador como responsable,
  -- en uno de los 3 estados que este panel muestra.
  SELECT
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'POR INICIAR' THEN 1 END),
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'INICIADA' THEN 1 END),
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'REABIERTO' THEN 1 END)
  FROM ASIGNACION_JK3 A
  WHERE A.COD_DESARROLLADOR_RESP = :V_COD_DESARROLLADOR
    AND A.NRO_TICKET IS NULL
  INTO :PENDIENTE_POR_INICIAR, :INICIADO, :REABIERTA;

  PENDIENTE_POR_INICIAR = COALESCE(PENDIENTE_POR_INICIAR, 0);
  INICIADO = COALESCE(INICIADO, 0);
  REABIERTA = COALESCE(REABIERTA, 0);

  SUSPEND;
END^

SET TERM ; ^
