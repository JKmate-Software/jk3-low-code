-- Change: ba-mis-tareas-responsable-fecha-compromiso
-- Bug preexistente (no introducido por este change, ya estaba así en
-- db-scripts/misTareas/aplicados/20260916-fecha-compromiso-tareas.sql): UDP_ASIGNACION_JK3
-- nunca hace RESULTADO = 1 tras el UPDATE, así que el frontend (fueExitoso(resultados)) interpreta
-- CUALQUIER edición de tarea (no solo la fecha de compromiso) como fallida, aunque el UPDATE se
-- haya ejecutado correctamente en la base. Confirmado en vivo contra DESARROLLO: se llamó al
-- webservice UDP_ASIGNACION_JK3 con un cambio de FECHA_COMPROMISO, la tabla ASIGNACION_JK3 quedó
-- actualizada, pero el RESULTADO devuelto fue 0 (el JS lo toma como error).
--
-- Fix: agregar RESULTADO = 1 antes del SUSPEND, igual que ya hace SET_ASIGNACION_JK3.

CREATE OR ALTER PROCEDURE UDP_ASIGNACION_JK3 (
    COD_ASIGNACION_JK3 INTEGER,
    NRO_TICKET VARCHAR(20),
    COD_DESARROLLADOR INTEGER,
    NOMBRE VARCHAR(200),
    DESCRIPCION BLOB SUB_TYPE TEXT,
    COD_DESARROLLADOR_MOD INTEGER,
    ES_DESCANSO SMALLINT,
    HORAS_ESTIMADAS INTEGER,
    PRIORIDAD INTEGER,
    COD_PROCESO_SISTEMA INTEGER,
    COD_TIPO_ASIGNACION_JK3 INTEGER,
    COD_EMPRESA INTEGER,
    COD_DESARROLLADOR_RESP INTEGER,
    FECHA_COMPROMISO TIMESTAMP
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE VARCHAR(300)
)
AS
BEGIN
   RESULTADO = 0;
   MENSAJE = '';
	UPDATE ASIGNACION_JK3 SET
      NRO_TICKET= :NRO_TICKET,
      COD_DESARROLLADOR= :COD_DESARROLLADOR,
      NOMBRE= :NOMBRE,
      DESCRIPCION= :DESCRIPCION,
      COD_DESARROLLADOR_MOD= :COD_DESARROLLADOR_MOD,
      ES_DESCANSO =:ES_DESCANSO,
      HORAS_ESTIMADAS = :HORAS_ESTIMADAS,
       PRIORIDAD = :PRIORIDAD,
	   COD_PROCESO_SISTEMA = :COD_PROCESO_SISTEMA,
	   COD_TIPO_ASIGNACION_JK3  = :COD_TIPO_ASIGNACION_JK3,
	   COD_EMPRESA  = :COD_EMPRESA,
	    COD_DESARROLLADOR_RESP  = :COD_DESARROLLADOR_RESP,
	    FECHA_COMPROMISO = :FECHA_COMPROMISO
  WHERE COD_ASIGNACION_JK3 = :COD_ASIGNACION_JK3  ;

    RESULTADO = 1;
    SUSPEND;
  END
