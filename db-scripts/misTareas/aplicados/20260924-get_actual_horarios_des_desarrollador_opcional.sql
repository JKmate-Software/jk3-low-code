-- Change: ba-mistareas-encurso-filtro-limite-permisos
-- Tarea JKmate: #6142 -- EN_CURSO respeta el filtro de desarrollador admin (vista "todos" incluida)
--
-- GET_ACTUAL_HORARIOS_DES pasa de exigir COD_DESARROLLADOR obligatorio a aceptarlo opcional
-- (NULL/undefined = todos los desarrolladores), mismo patron "(:PARAM IS NULL OR ...)" ya usado en
-- el resto de los filtros de GET_ASIGNACION_DESARROLLADORES (ver design.md, Decision 2).
--
-- NOTA de nombres (ver AskUserQuestion respondida en esta sesion): el design.md original pedia
-- agregar la columna de salida como "COD_DESARROLLADOR", pero ese nombre ya lo usa el parametro de
-- ENTRADA de este mismo procedure -- Firebird no permite que un parametro de entrada y una columna
-- de RETURNS compartan nombre en el mismo modulo PSQL (falla al compilar). Se decidio, confirmado
-- por el desarrollador, renombrar SOLO la columna de salida nueva a COD_DESARROLLADOR_TAREA, sin
-- tocar el parametro de entrada ni el webservice ya registrado (incluye tasks 2.1/3.1/3.2 de este
-- change, que ya usan COD_DESARROLLADOR_TAREA en el JS en vez de COD_DESARROLLADOR).
--
-- Riesgo ALTO ya señalado en proposal.md - Impact: GET_ACTUAL_HORARIOS_DES tambien lo usa
-- abm/control_horarios_desarrolladores (FORM_SCRIPTS), que sigue enviando siempre un
-- COD_DESARROLLADOR real (no se lo toca en este change) -- el nuevo branch IS NULL solo se activa
-- cuando el parametro llega vacio, que hoy nunca ocurre desde ese formulario. Columna agregada es
-- aditiva (acceso por nombre de campo en ambos consumidores conocidos, no posicional).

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
    COD_DESARROLLADOR_TAREA INTEGER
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
      H.COD_DESARROLLADOR
    FROM
      HORARIOS_DESARROLLADORES H
      INNER JOIN ASIGNACION_JK3 A ON A.COD_ASIGNACION_JK3 = H.COD_ASIGNACION_JK3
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
      :COD_DESARROLLADOR_TAREA
  DO
    SUSPEND;
END
