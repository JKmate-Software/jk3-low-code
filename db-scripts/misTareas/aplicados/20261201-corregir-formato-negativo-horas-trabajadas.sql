/*
  Change: ba-fix-sobrescritura-horas-control-horarios
  Tarea JKmate: #7037 -- Corregir sobrescritura de registros al editar horas manualmente
  (Control de Horarios)

  EDITAR_HORARIO_MANUAL (ver corregir-editar-horario-manual-insert.sql) ahora permite insertar un
  registro con duracion NEGATIVA: es una resta al total de la tarea (no una ventana de trabajo real),
  necesaria para que el desarrollador pueda bajar el total de horas por debajo de lo ya acumulado en
  registros previos preservados (caso de uso real: "me olvide de pausar la tarea").

  La formula de HORAS_TRABAJADAS de GET_HORARIOS_ASIGNACION (sin cambios desde su alta en
  20261130-alerta-inactividad-edicion-horas-mistareas.sql) usa division/modulo entero directo sobre
  DATEDIFF, que trunca hacia cero y deja el resto con signo propio -- para un DATEDIFF negativo (ej.
  -130 minutos) da "-2:-10" en vez de "-2:10". Este script separa el signo del valor absoluto antes
  de formatear, para que una duracion negativa se vea legible.

  Unico cambio respecto del script ya aplicado (corregir-orden-get-horarios-asignacion.sql): la
  expresion de HORAS_TRABAJADAS. Mismos parametros, mismas columnas de RETURNS, mismo ORDER BY
  (COD_HORARIOS_DESARROLLADORES DESC, ya corregido).

  NOTA POSTERIOR (mismo dia): esta version usa ABS(), que en esta instancia de Firebird promueve el
  entero de DATEDIFF a DOUBLE PRECISION (UDF externo clasico) y rompe el VARCHAR(10) con
  "arithmetic exception, numeric overflow, or string truncation" incluso para duraciones chicas.
  Reemplazada el mismo dia por 20261201-corregir-formato-negativo-horas-trabajadas-sin-abs.sql (usa
  CASE WHEN ... THEN -dif ELSE dif END en vez de ABS(), preservando el tipo entero). Se deja este
  archivo como registro de lo que efectivamente se corrio contra la base, aunque haya sido corregido
  casi de inmediato.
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
		     CASE WHEN datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp)) < 0 THEN '-' ELSE '' END
		           || (abs(datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))) / 60)
               || ':' ||
                lpad (abs(datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))) - (abs(datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))) /60 *60), 2, '0')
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
