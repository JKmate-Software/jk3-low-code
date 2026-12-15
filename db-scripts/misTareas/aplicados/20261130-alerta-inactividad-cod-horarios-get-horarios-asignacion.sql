/*
  Change: ba-alerta-inactividad-edicion-horas-mistareas
  Tarea JKmate: #7020

  Ajuste descubierto durante la implementacion de la task 4.4 (edicion manual de horas): para poder
  invocar EDITAR_HORARIO_MANUAL hace falta saber el COD_HORARIOS_DESARROLLADORES del registro mas
  reciente de la tarea, y GET_HORARIOS_ASIGNACION (que alimenta visorHistorial()/#contenedor-historial,
  de donde se lee el historial) no lo devuelve. Se agrega al final del RETURNS/SELECT/INTO, sin tocar
  ninguna columna existente -- mismo riesgo BAJO ya evaluado en proposal.md - Impact (agregar columnas
  de salida no rompe un SELECT por nombre de columna) para los 3 consumidores de este procedure
  (abm/misTareas, abm/control_horarios_desarrolladores, abm/panel_desarrolladores).
*/

SET TERM ^ ;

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
    ALIAS_USUARIO VARCHAR(50),
    ES_EDITADO_MANUAL SMALLINT,
    MOTIVO_EDICION_MANUAL BLOB SUB_TYPE TEXT,
    COD_HORARIOS_DESARROLLADORES INTEGER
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
    (SELECT FIRST 1 COALESCE(US.NOMBRE, US.ALIAS) FROM USUARIOS US WHERE US.COD_DESARROLLADOR = H.COD_DESARROLLADOR),
    H.ES_EDITADO_MANUAL,
    H.MOTIVO_EDICION_MANUAL,
    H.COD_HORARIOS_DESARROLLADORES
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
      :ALIAS_USUARIO,
      :ES_EDITADO_MANUAL,
      :MOTIVO_EDICION_MANUAL,
      :COD_HORARIOS_DESARROLLADORES
  DO
   SUSPEND;
END
^

SET TERM ; ^
