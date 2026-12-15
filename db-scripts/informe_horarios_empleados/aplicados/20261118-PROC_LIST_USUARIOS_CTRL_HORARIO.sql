-- Change: gr-consulta-horarios-usuarios | Task: 1.2 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-18
-- SP nuevo (no existe en DESARROLLO). Inverso: DROP PROCEDURE PROC_LIST_USUARIOS_CTRL_HORARIO;
-- Requiere USUARIOS.REQUIERE_CONTROL_HORARIO (change gr-usuarios-requiere-control-horario).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_USUARIOS_CTRL_HORARIO (
  P_SOLO_CON_CONTROL SMALLINT)
RETURNS (
  COD_USUARIO INTEGER,
  ALIAS VARCHAR(50),
  NOMBRE VARCHAR(50),
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_LIST_USUARIOS_CTRL_HORARIO
  Descripción: Lista los usuarios activos (FECHA_BAJA NULL o mayor o igual a hoy, mismo criterio que
    PROC_GET_USUARIOS_ACTIVOS) para el filtro de usuarios del formulario "Informe Horarios
    Empleados" (abm/informe_horarios_empleados, 1125015039). Con P_SOLO_CON_CONTROL = 1, solo los que tienen
    REQUIERE_CONTROL_HORARIO = 1; con 0 o NULL, todos los activos. Ordenado por ALIAS.
    No devuelve CLAVE_ACCESO ni otros datos de acceso. Sin usuarios: cero filas.
  Última modificación: 2026-11-18 - tarea 6802
*/
BEGIN
  FOR
    SELECT U.COD_USUARIO, U.ALIAS, U.NOMBRE
    FROM USUARIOS U
    WHERE (U.FECHA_BAJA IS NULL OR U.FECHA_BAJA >= CURRENT_DATE)
      AND (COALESCE(:P_SOLO_CON_CONTROL, 0) = 0 OR U.REQUIERE_CONTROL_HORARIO = 1)
    ORDER BY U.ALIAS
    INTO :COD_USUARIO, :ALIAS, :NOMBRE
  DO
  BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    SUSPEND;
  END
END^

SET TERM ; ^
