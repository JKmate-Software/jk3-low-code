-- Change: jr-tarea-7011-copiar-conceptos-plantilla-liq | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: jr-tarea-7011-copiar-conceptos-plantilla-liq
-- Formulario: abm/plantilla_liquidacion_haberes (100924740)
-- SP nuevo: lista los empleados que tienen plantilla de liquidacion con al menos un concepto.
-- Es el DATASET del SELECT AJAX "Empleado Ejemplo" (CAMPO_CLAVE_DATASET COD_EMPLEADO,
-- CAMPO_DESC_DATASET APELLIDO_NOMBRE).
-- Inverso: DROP PROCEDURE PROC_LIST_EMPL_CON_PLANT_LIQ;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_EMPL_CON_PLANT_LIQ
RETURNS (
    COD_EMPLEADO INTEGER,
    APELLIDO_NOMBRE VARCHAR(100),
    LEGAJO INTEGER,
    COD_PLANTILLA_LIQUIDACION INTEGER,
    CANT_CONCEPTOS INTEGER
)
AS
/*
  Nombre: PROC_LIST_EMPL_CON_PLANT_LIQ
  Descripcion: Lista los empleados que tienen plantilla de liquidacion (PLANTILLAS_LIQUIDACIONES)
               con al menos un concepto en DET_PLANTILLAS_LIQUIDACIONES, con la cantidad de
               conceptos, ordenados por APELLIDO_NOMBRE. Origen del SELECT AJAX "Empleado Ejemplo"
               del formulario abm/plantilla_liquidacion_haberes. Solo lectura.
  Ultima modificacion: 2026-11-30
*/
BEGIN
  FOR
    SELECT E.COD_EMPLEADO,
           E.APELLIDO_NOMBRE,
           E.LEGAJO,
           P.COD_PLANTILLA_LIQUIDACION,
           COUNT(*)
      FROM PLANTILLAS_LIQUIDACIONES P
      JOIN EMPLEADOS E ON E.COD_EMPLEADO = P.COD_EMPLEADO
      JOIN DET_PLANTILLAS_LIQUIDACIONES D ON D.COD_PLANTILLA_LIQUIDACION = P.COD_PLANTILLA_LIQUIDACION
     GROUP BY E.COD_EMPLEADO, E.APELLIDO_NOMBRE, E.LEGAJO, P.COD_PLANTILLA_LIQUIDACION
     ORDER BY E.APELLIDO_NOMBRE ASC
      INTO :COD_EMPLEADO,
           :APELLIDO_NOMBRE,
           :LEGAJO,
           :COD_PLANTILLA_LIQUIDACION,
           :CANT_CONCEPTOS
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
