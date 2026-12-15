-- Change: amo-informe-egresos-motivo | Task: 2.5 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.5
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_LIST_GRILLA_SELECCIONES (DATASET del SELECT AJAX SEL_SELECCION; no se expone como webservice)
  Requiere: script 01.
  Inverso (antes de borrar las tablas del script 01):
    DROP PROCEDURE PROC_LIST_GRILLA_SELECCIONES;

  Archivo solo ASCII a proposito (base ISO8859_1).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_GRILLA_SELECCIONES (
    P_COD_PROCESO_SISTEMA INTEGER,
    P_CONTROL_GRILLA VARCHAR(50)
)
RETURNS (
    COD_GRILLA_SELECCION INTEGER,
    NOMBRE VARCHAR(100),
    USUARIO_CREA VARCHAR(50),
    FECHA_HORA_ALTA TIMESTAMP,
    USUARIO_MODIFICA VARCHAR(50),
    FECHA_HORA_MODIFICACION TIMESTAMP
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_GRILLA_SELECCIONES
    Descripcion: Selecciones guardadas de una grilla (formulario + ID del control), de todos los usuarios,
      ordenadas por nombre. Alimenta el desplegable de selecciones guardadas.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  FOR
    SELECT G.COD_GRILLA_SELECCION, G.NOMBRE, UC.ALIAS, G.FECHA_HORA_ALTA, UM.ALIAS, G.FECHA_HORA_MODIFICACION
    FROM GRILLA_SELECCIONES G
    LEFT JOIN USUARIOS UC ON UC.COD_USUARIO = G.COD_USUARIO_CREA
    LEFT JOIN USUARIOS UM ON UM.COD_USUARIO = G.COD_USUARIO_MODIFICA
    WHERE G.COD_PROCESO_SISTEMA = :P_COD_PROCESO_SISTEMA
      AND UPPER(G.CONTROL_GRILLA) = UPPER(TRIM(:P_CONTROL_GRILLA))
    ORDER BY UPPER(G.NOMBRE)
    INTO :COD_GRILLA_SELECCION, :NOMBRE, :USUARIO_CREA, :FECHA_HORA_ALTA, :USUARIO_MODIFICA,
      :FECHA_HORA_MODIFICACION
  DO
    SUSPEND;
END^

SET TERM ; ^
