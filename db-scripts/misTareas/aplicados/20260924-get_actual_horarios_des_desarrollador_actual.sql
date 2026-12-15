-- Change: ba-mistareas-encurso-filtro-limite-permisos
-- Tarea JKmate: #6142 -- avatar en blanco ("Sin asignar") en tarjetas de descanso en EN_CURSO
--
-- Bug (probablemente preexistente, no introducido por este change, pero detectado durante la
-- prueba de la vista combinada de admin de este mismo change): recargarTareas() empuja a
-- listaGeneral la fila cruda de GET_ACTUAL_HORARIOS_DES cuando una tarea de descanso activa
-- (ES_DESCANSO = 1) no aparece en el resultado de GET_ASIGNACION_DESARROLLADORES (ej. su
-- FECHA_HORA_CREA queda fuera del rango FECHA_INICIO_D/H del filtro vigente). Esa fila cruda no
-- trae DESARROLLADOR_ACTUAL (nombre) -- sólo COD_DESARROLLADOR_TAREA (código) -- y construirTarea()
-- arma el avatar con `tarea.DESARROLLADOR_ACTUAL`, así que queda "-"/"Sin asignar".
--
-- Fix: agregar DESARROLLADOR_ACTUAL VARCHAR(50) a GET_ACTUAL_HORARIOS_DES (join a DESARROLLADORES
-- por H.COD_DESARROLLADOR, mismo alias/nombre de columna que ya usa GET_ASIGNACION_DESARROLLADORES
-- para su propio DESARROLLADOR_ACTUAL), para que el JS no necesite ningún mapeo adicional -- el
-- campo llega listo con el mismo nombre en cualquiera de los dos casos (fila de listaGeneral o fila
-- cruda empujada desde GET_ACTUAL_HORARIOS_DES).
--
-- Columna agregada al final del RETURNS (aditivo, no reordena ni renombra columnas existentes).

CREATE OR ALTER PROCEDURE GET_ACTUAL_HORARIOS_DES (
    COD_DESARROLLADOR INTEGER
)
RETURNS (
    COD_HORARIOS_DESARROLLADORES INTEGER,
    COD_ASIGNACION_JK3 INTEGER,
    NOMBRE_ASIGNACION VARCHAR(200),
    ESTADO_ASIGNACION VARCHAR(35),
    NRO_TICKET VARCHAR(20),
    HORARIO_INICIO TIMESTAMP,
    HORARIO_FIN TIMESTAMP,
    ES_DESCANSO SMALLINT,
    PORCENTAJE_INI NUMERIC(18, 3),
    COD_DESARROLLADOR_TAREA INTEGER,
    DESARROLLADOR_ACTUAL VARCHAR(50)
)
AS
BEGIN
  FOR
    SELECT
      H.COD_HORARIOS_DESARROLLADORES,
      H.COD_ASIGNACION_JK3,
      A.NOMBRE AS NOMBRE_ASIGNACION,
      H.ESTADO_ASIGNACION,
      A.NRO_TICKET,
      H.HORARIO_INICIO,
      H.HORARIO_FIN,
      A.ES_DESCANSO,
      H.PORCENTAJE_INI,
      H.COD_DESARROLLADOR,
      D.NOMBRE AS DESARROLLADOR_ACTUAL
    FROM
      HORARIOS_DESARROLLADORES H
      INNER JOIN ASIGNACION_JK3 A ON A.COD_ASIGNACION_JK3 = H.COD_ASIGNACION_JK3
      LEFT JOIN DESARROLLADORES D ON D.COD_DESARROLLADOR = H.COD_DESARROLLADOR
    WHERE
      (:COD_DESARROLLADOR IS NULL OR H.COD_DESARROLLADOR = :COD_DESARROLLADOR)
      AND H.HORARIO_FIN IS NULL
    INTO
      :COD_HORARIOS_DESARROLLADORES,
      :COD_ASIGNACION_JK3,
      :NOMBRE_ASIGNACION,
      :ESTADO_ASIGNACION,
      :NRO_TICKET,
      :HORARIO_INICIO,
      :HORARIO_FIN,
      :ES_DESCANSO,
      :PORCENTAJE_INI,
      :COD_DESARROLLADOR_TAREA,
      :DESARROLLADOR_ACTUAL
  DO
    SUSPEND;
END
