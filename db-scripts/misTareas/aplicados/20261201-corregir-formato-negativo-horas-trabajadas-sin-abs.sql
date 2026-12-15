/*
  Change: ba-fix-sobrescritura-horas-control-horarios
  Tarea JKmate: #7037 -- Corregir sobrescritura de registros al editar horas manualmente
  (Control de Horarios)

  Corrige un bug introducido por corregir-formato-negativo-horas-trabajadas.sql (ya aplicado hoy):
  ese script usaba ABS() para formatear HORAS_TRABAJADAS con duraciones negativas, pero en esta
  instancia de Firebird ABS() promueve el entero de DATEDIFF a DOUBLE PRECISION (UDF externo
  clasico) -- la division deja de ser entera y el || concatena el decimal completo
  (ej. "0.01666666666666667:0."), lo que desborda el VARCHAR(10) con "arithmetic exception, numeric
  overflow, or string truncation" incluso para duraciones chicas (confirmado: rompia con
  HORARIO_FIN/HORARIO_INICIO de cualquier tarea, no solo las nuevas con resta negativa).

  Este script reemplaza ABS() por CASE WHEN dif < 0 THEN -dif ELSE dif END (negacion directa sobre
  el entero, sin funcion), que preserva el tipo y no fuerza promocion a DOUBLE PRECISION. Verificado
  contra datos reales (HORARIOS_DESARROLLADORES existentes) que da el formato H:MM esperado para
  positivos chicos, positivos grandes y negativos.

  Unico cambio respecto del script recien aplicado: la expresion de HORAS_TRABAJADAS (de ABS() a
  CASE). Mismos parametros, mismas columnas de RETURNS, mismo ORDER BY (COD_HORARIOS_DESARROLLADORES
  DESC, ya corregido).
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
		           || (
		                CASE WHEN datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp)) < 0
		                  THEN -datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))
		                  ELSE datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))
		                END / 60
		              )
               || ':' ||
                lpad (
                  (
                    CASE WHEN datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp)) < 0
                      THEN -datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))
                      ELSE datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))
                    END
                  )
                  - (
                      CASE WHEN datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp)) < 0
                        THEN -datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))
                        ELSE datediff (minute , H.HORARIO_INICIO, COALESCE(H.HORARIO_FIN,current_timestamp))
                      END / 60 * 60
                    )
                , 2, '0')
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
