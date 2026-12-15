-- Tarea JKmate #6518 -- Mejoras UX modal detalle de tarea - abm/misTareas
-- Change: ba-mejoras-ux-modal-detalle-tarea
--
-- GET_HORARIOS_ASIGNACION devuelve ALIAS_USUARIO como el alias puro del desarrollador,
-- a diferencia de los otros procedures usados por el modal de detalle de tarea
-- (PROC_GET_MENSAJES_ASIGNACION, PROC_GET_TAREAS_ASOCIADAS, PROC_GET_AGENDAS_TICKET_ADMIN),
-- que ya devuelven COALESCE(NOMBRE, ALIAS). Se agrega el mismo fallback para que el panel
-- de Planificación deje de mostrar solo alias.
--
-- No cambia nombre ni tipo del campo de salida (sigue siendo ALIAS_USUARIO VARCHAR(50)),
-- solo el valor que contiene -- riesgo BAJO para los consumidores detectados
-- (abm/control_horarios_desarrolladores, abm/panel_desarrolladores, abm/misTareas).

CREATE OR ALTER PROCEDURE GET_HORARIOS_ASIGNACION (
    COD_ASIGNACION_JK3 INTEGER
)
RETURNS (
    NOMBRE_ASIGNACION VARCHAR(200),
    ESTADO_ASIGNACION VARCHAR(35),
    NRO_TICKET VARCHAR(20),
    HORARIO_INICIO TIMESTAMP,
    HORARIO_FIN TIMESTAMP,
    HORAS_TRABAJADAS VARCHAR(10),
    PORCENTAJE_INI NUMERIC(18, 3),
    PORCENTAJE_FIN NUMERIC(18, 3),
    TIPO_ASIGNACION VARCHAR(100),
    NOTA BLOB SUB_TYPE TEXT,
    NOTA_FIN BLOB SUB_TYPE TEXT,
    ALIAS_USUARIO VARCHAR(50)
)
AS
BEGIN
FOR
		SELECT
		  A.NOMBRE AS NOMBRE_ASIGNACION,
		  H.ESTADO_ASIGNACION,
		  A.NRO_TICKET,
		  H.HORARIO_INICIO,
		  H.HORARIO_FIN,
		   (
		           (datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp)) / 60)
               || ':' ||
                lpad (datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp)) - (datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp)) /60 *60), 2, '0')
    ) as HORAS_TRABAJADAS,
    H.PORCENTAJE_INI,
    H.PORCENTAJE_FIN,
    TIP.NOMBRE AS  TIPO_ASIGNACION,
    H.NOTA,
    h.NOTA_FIN,
    (SELECT FIRST 1 COALESCE(US.NOMBRE, US.ALIAS) FROM USUARIOS US WHERE US.COD_DESARROLLADOR = H.COD_DESARROLLADOR)
		FROM
		HORARIOS_DESARROLLADORES H
		INNER JOIN ASIGNACION_JK3 A ON A.COD_ASIGNACION_JK3 = H.COD_ASIGNACION_JK3
    LEFT JOIN TIPO_ASIGNACION_JK3 TIP ON TIP.COD_TIPO_ASIGNACION_JK3 = H.COD_TIPO_ASIGNACION_JK3
  WHERE
     H.COD_ASIGNACION_JK3 = :COD_ASIGNACION_JK3
     order by  H.HORARIO_INICIO desc
INTO
      :NOMBRE_ASIGNACION,
      :ESTADO_ASIGNACION,
	    :NRO_TICKET,
      :HORARIO_INICIO,
      :HORARIO_FIN,
      :HORAS_TRABAJADAS,
      :PORCENTAJE_INI,
      :PORCENTAJE_FIN,
      :TIPO_ASIGNACION,
      :NOTA,
      :NOTA_FIN,
      :ALIAS_USUARIO
  DO
   SUSPEND;
END
