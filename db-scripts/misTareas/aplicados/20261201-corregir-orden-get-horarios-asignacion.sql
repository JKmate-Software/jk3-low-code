/*
  Change: ba-fix-sobrescritura-horas-control-horarios
  Tarea JKmate: #7037 -- Corregir sobrescritura de registros al editar horas manualmente
  (Control de Horarios)

  GET_HORARIOS_ASIGNACION hoy ordena por H.HORARIO_INICIO DESC para determinar "el registro mas
  reciente de la tarea" -- tanto para el orden visual del panel "Control de horarios" como para que
  el modal de edicion manual (abrirModalEditarHorasManual, registrosHorario[0]) sepa sobre que
  registro anclar la proxima edicion.

  Una edicion manual (EDITAR_HORARIO_MANUAL, ver corregir-editar-horario-manual-insert.sql)
  recalcula HORARIO_INICIO hacia atras, para que la suma total de horas de la tarea de el valor
  ingresado. Eso significa que un registro recien insertado por una edicion puede quedar con un
  HORARIO_INICIO mas viejo que otro registro real posterior de la misma tarea (por ejemplo, un
  fichaje de pausar/reanudar hecho despues) -- ordenar por HORARIO_INICIO dejo de ser un proxy
  valido de "orden de creacion/accion" en cuanto hay backdating de por medio. Confirmado con datos
  reales: dos ediciones manuales consecutivas sobre la misma tarea quedaron con valores identicos
  porque ambas tomaron como "mas reciente" el mismo registro de fichaje automatico (cuyo
  HORARIO_INICIO real seguia siendo mas tardio que el HORARIO_INICIO backdateado de la primera
  edicion).

  Este script cambia el ORDER BY a H.COD_HORARIOS_DESARROLLADORES DESC: el PK es secuencial
  (GEN_ID), asi que siempre refleja el orden real de creacion de cada registro, sin importar que
  HORARIO_INICIO calculado tenga. Sin cambios de parametros ni columnas de RETURNS -- unicamente el
  criterio de orden de las filas devueltas.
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
    COD_HORARIOS_DESARROLLADORES INTEGER,
    DURACION_ANTERIOR_MIN INTEGER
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
    H.COD_HORARIOS_DESARROLLADORES,
    H.DURACION_ANTERIOR_MIN
		FROM
		HORARIOS_DESARROLLADORES H
		INNER JOIN ASIGNACION_JK3 A ON A.COD_ASIGNACION_JK3 = H.COD_ASIGNACION_JK3
    LEFT JOIN TIPO_ASIGNACION_JK3 TIP ON TIP.COD_TIPO_ASIGNACION_JK3 = H.COD_TIPO_ASIGNACION_JK3
  WHERE
     H.COD_ASIGNACION_JK3 = :COD_ASIGNACION_JK3
     order by  H.COD_HORARIOS_DESARROLLADORES desc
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
      :COD_HORARIOS_DESARROLLADORES,
      :DURACION_ANTERIOR_MIN
  DO
   SUSPEND;
END
^

SET TERM ; ^
