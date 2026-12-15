-- Change: amo-informe-egresos-motivo | Task: 2.3 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.3
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_INS_GRILLA_SELECCION (publico, expuesto por el webservice del mismo nombre - boton "Guardar como")
  Requiere: scripts 01 y 02.
  Inverso (antes de borrar el script 02):
    DROP PROCEDURE PROC_INS_GRILLA_SELECCION;

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes se redactaron sin acentos.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_GRILLA_SELECCION (
    P_NOMBRE VARCHAR(100),
    P_COD_PROCESO_SISTEMA INTEGER,
    P_CONTROL_GRILLA VARCHAR(50),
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
    Nombre: PROC_INS_GRILLA_SELECCION
    Descripcion: Crea una seleccion guardada de grilla (boton "Guardar como") con el nombre y las claves
      marcadas (P_VALORES, separadas por '|'). Valida nombre vacio, nombre repetido para el mismo formulario y
      control (sin distinguir mayusculas), datos de origen y que haya al menos un valor. Devuelve una fila con
      RESULTADO/MENSAJE_ERROR y el COD_GRILLA_SELECCION creado.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  RESULTADO = 0;
  COD_GRILLA_SELECCION = NULL;
  NOMBRE = NULLIF(TRIM(:P_NOMBRE), '');
  P_CONTROL_GRILLA = NULLIF(TRIM(:P_CONTROL_GRILLA), '');

  IF (:NOMBRE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Ingrese un nombre para la seleccion';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_PROCESO_SISTEMA IS NULL OR :P_CONTROL_GRILLA IS NULL OR :P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan el formulario, la grilla o el usuario de la seleccion';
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

  IF (EXISTS (
    SELECT 1
    FROM GRILLA_SELECCIONES G
    WHERE G.COD_PROCESO_SISTEMA = :P_COD_PROCESO_SISTEMA
      AND UPPER(G.CONTROL_GRILLA) = UPPER(:P_CONTROL_GRILLA)
      AND UPPER(TRIM(G.NOMBRE)) = UPPER(:NOMBRE))) THEN
  BEGIN
    MENSAJE_ERROR = 'Ya existe una seleccion con el nombre ' || :NOMBRE
      || '. Elija otro nombre, o carguela y use Guardar';
    SUSPEND;
    EXIT;
  END

  BEGIN
    COD_GRILLA_SELECCION = GEN_ID(GEN_GRILLA_SELECCIONES, 1);

    INSERT INTO GRILLA_SELECCIONES (
      COD_GRILLA_SELECCION, NOMBRE, COD_PROCESO_SISTEMA, CONTROL_GRILLA, COD_USUARIO_CREA, FECHA_HORA_ALTA)
    VALUES (
      :COD_GRILLA_SELECCION, :NOMBRE, :P_COD_PROCESO_SISTEMA, :P_CONTROL_GRILLA, :P_COD_USUARIO,
      CURRENT_TIMESTAMP);

    EXECUTE PROCEDURE PRV_SET_DET_GRILLA_SELECCION(:COD_GRILLA_SELECCION, :P_VALORES);

    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    WHEN ANY DO
    BEGIN
      RESULTADO = 0;
      COD_GRILLA_SELECCION = NULL;
      MENSAJE_ERROR = 'No se pudo guardar la seleccion (SQLCODE ' || SQLCODE || ', GDSCODE ' || GDSCODE || ')';
    END
  END

  SUSPEND;
END^

SET TERM ; ^
