-- Change: amo-informe-egresos-motivo | Task: 2.2 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.2
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PRV_SET_DET_GRILLA_SELECCION (privado, lo llaman PROC_INS_GRILLA_SELECCION y PROC_MOD_GRILLA_SELECCION)
  Requiere: script 01 (DET_GRILLA_SELECCIONES).
  Inverso (antes de borrar las tablas del script 01, despues de borrar los scripts 03 y 04):
    DROP PROCEDURE PRV_SET_DET_GRILLA_SELECCION;

  Archivo solo ASCII a proposito (base ISO8859_1).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_SET_DET_GRILLA_SELECCION (
    P_COD_GRILLA_SELECCION INTEGER,
    P_VALORES BLOB SUB_TYPE TEXT
)
AS
BEGIN
  /*
    Nombre: PRV_SET_DET_GRILLA_SELECCION
    Descripcion: Reemplaza el detalle de una seleccion guardada de grilla por los valores recibidos
      (claves numericas separadas por '|'). Descarta valores vacios y repetidos.
    Precondiciones: P_COD_GRILLA_SELECCION existe en GRILLA_SELECCIONES y P_VALORES tiene al menos un valor
      numerico (lo validan PROC_INS_GRILLA_SELECCION / PROC_MOD_GRILLA_SELECCION).
    Postcondiciones: DET_GRILLA_SELECCIONES de esa seleccion queda exactamente con los valores de P_VALORES.
      Un valor no numerico levanta el error de conversion de Firebird y deja la transaccion sin cambios.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  DELETE FROM DET_GRILLA_SELECCIONES D
  WHERE D.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION;

  INSERT INTO DET_GRILLA_SELECCIONES (COD_GRILLA_SELECCION, VALOR)
  SELECT DISTINCT :P_COD_GRILLA_SELECCION, CAST(TRIM(CAST(S.PART AS VARCHAR(30))) AS BIGINT)
  FROM SPLIT_STRING2(:P_VALORES, '|') S
  WHERE TRIM(CAST(S.PART AS VARCHAR(30))) <> '';
END^

SET TERM ; ^
