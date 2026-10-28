-- Change: amo-informe-egresos-motivo | Task: 2.4 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.4
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_MOD_GRILLA_SELECCION (publico, expuesto por el webservice del mismo nombre - boton "Guardar")
  Requiere: scripts 01 y 02.
  Inverso (antes de borrar el script 02):
    DROP PROCEDURE PROC_MOD_GRILLA_SELECCION;

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes se redactaron sin acentos.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_MOD_GRILLA_SELECCION (
    P_COD_GRILLA_SELECCION INTEGER,
    P_COD_USUARIO INTEGER,
    P_VALORES BLOB SUB_TYPE TEXT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_GRILLA_SELECCION INTEGER,
    NOMBRE VARCHAR(100)
)
AS
DECLARE VARIABLE CANT_VALORES INTEGER;
BEGIN
  /*
    Nombre: PROC_MOD_GRILLA_SELECCION
    Descripcion: Reemplaza las claves de una seleccion guardada de grilla existente (boton "Guardar") por las
      marcadas (P_VALORES, separadas por '|'). Puede hacerlo cualquier usuario: conserva NOMBRE y
      COD_USUARIO_CREA y registra COD_USUARIO_MODIFICA / FECHA_HORA_MODIFICACION. Devuelve una fila con
      RESULTADO/MENSAJE_ERROR.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  RESULTADO = 0;
  COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION;
  NOMBRE = NULL;

  IF (:P_COD_GRILLA_SELECCION IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Cargue una seleccion guardada para modificarla, o use Guardar como para crear una nueva';
    SUSPEND;
    EXIT;
  END

  SELECT G.NOMBRE
  FROM GRILLA_SELECCIONES G
  WHERE G.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION
  INTO :NOMBRE;

  IF (:NOMBRE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'La seleccion ' || :P_COD_GRILLA_SELECCION || ' no existe';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el usuario que modifica la seleccion';
    SUSPEND;
    EXIT;
  END

  CANT_VALORES = 0;
  IF (:P_VALORES IS NOT NULL) THEN
    SELECT COUNT(*)
    FROM SPLIT_STRING2(:P_VALORES, '|') S
    WHERE TRIM(CAST(S.PART AS VARCHAR(30))) <> ''
    INTO :CANT_VALORES;

  IF (:CANT_VALORES = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'Marque al menos una fila de la grilla para guardar la seleccion';
    SUSPEND;
    EXIT;
  END

  BEGIN
    UPDATE GRILLA_SELECCIONES G
    SET G.COD_USUARIO_MODIFICA = :P_COD_USUARIO,
        G.FECHA_HORA_MODIFICACION = CURRENT_TIMESTAMP
    WHERE G.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION;

    EXECUTE PROCEDURE PRV_SET_DET_GRILLA_SELECCION(:P_COD_GRILLA_SELECCION, :P_VALORES);

    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    WHEN ANY DO
    BEGIN
      RESULTADO = 0;
      MENSAJE_ERROR = 'No se pudo guardar la seleccion (SQLCODE ' || SQLCODE || ', GDSCODE ' || GDSCODE || ')';
    END
  END

  SUSPEND;
END^

SET TERM ; ^
