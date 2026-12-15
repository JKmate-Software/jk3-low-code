-- Change: gr-consulta-horarios-usuarios | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-18
-- SP nuevo (no existe en DESARROLLO). Inverso: DROP PROCEDURE PROC_LIST_HORARIOS_USUARIOS;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_HORARIOS_USUARIOS (
  P_FECHA_DESDE DATE,
  P_FECHA_HASTA DATE,
  P_LISTA_USUARIOS VARCHAR(2000))
RETURNS (
  COD_USUARIO INTEGER,
  NOMBRE VARCHAR(50),
  ACCION VARCHAR(15),
  TIPO_RESGISTRO VARCHAR(1),
  FECHA_HORA TIMESTAMP,
  PERIODO INTEGER,
  HORAS_PERIODO NUMERIC(18, 4),
  SUCURSAL VARCHAR(100),
  FRANJA_HORARIA VARCHAR(50),
  TIPO_MARCACION VARCHAR(50),
  OBSERVACIONES BLOB SUB_TYPE TEXT,
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_LIST_HORARIOS_USUARIOS
  Descripción: Lista las marcaciones de REGISTRO_HORARIO entre P_FECHA_DESDE (00:00) y P_FECHA_HASTA
    (día completo) de todos los usuarios (P_LISTA_USUARIOS NULL o vacío) o de los COD_USUARIO de la
    lista separada por coma (tolera espacios y duplicados; ignora elementos no numéricos y códigos
    inexistentes). Lo usa el formulario "Informe Horarios Empleados"
    (abm/informe_horarios_empleados, 1125015039) por el webservice del mismo nombre.
    - ACCION: 'Salida' si TIPO_RESGISTRO es O/E, si no 'Entrada'.
    - HORAS_PERIODO: solo en la fila de salida; 0 en la de entrada (mismo criterio que
      CONSULTA_HORARIOS), para no contar dos veces las horas del par.
    - SUCURSAL: SUCURSALES.NOMBRE donde LEGAJO_EXTERNO = LOCATION_ID como texto; NULL si no hay.
    - Fechas NULL o desde > hasta: una fila con RESULTADO = 0. Sin marcaciones: cero filas.
    - Con lista, recorre usuario por usuario para usar IDX_REGISTRO_HORARIOZ (COD_USUARIO, FECHA).
  Última modificación: 2026-11-18 - tarea 6802
*/
DECLARE VARIABLE V_FECHA_HASTA_EXCL DATE;
DECLARE VARIABLE V_COD_USUARIO INTEGER;
BEGIN
  IF (:P_FECHA_DESDE IS NULL OR :P_FECHA_HASTA IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe indicar la fecha desde y la fecha hasta';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_DESDE > :P_FECHA_HASTA) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'La fecha desde no puede ser mayor que la fecha hasta';
    SUSPEND;
    EXIT;
  END

  V_FECHA_HASTA_EXCL = DATEADD(1 DAY TO :P_FECHA_HASTA);

  IF (TRIM(COALESCE(:P_LISTA_USUARIOS, '')) = '') THEN
  BEGIN
    /* Todos los usuarios */
    FOR
      SELECT R.COD_USUARIO, U.ALIAS, R.TIPO_RESGISTRO, R.FECHA, R.PERIODO, R.HORAS_PERIODO,
             (SELECT FIRST 1 S.NOMBRE FROM SUCURSALES S
               WHERE S.LEGAJO_EXTERNO = CAST(R.LOCATION_ID AS VARCHAR(20))),
             R.FRANJA_HORARIA, R.TIPO_MARCACION, R.OBSERVACIONES
      FROM REGISTRO_HORARIO R
      INNER JOIN USUARIOS U ON U.COD_USUARIO = R.COD_USUARIO
      WHERE R.FECHA >= :P_FECHA_DESDE
        AND R.FECHA < :V_FECHA_HASTA_EXCL
      ORDER BY R.COD_USUARIO, R.FECHA
      INTO :COD_USUARIO, :NOMBRE, :TIPO_RESGISTRO, :FECHA_HORA, :PERIODO, :HORAS_PERIODO,
           :SUCURSAL, :FRANJA_HORARIA, :TIPO_MARCACION, :OBSERVACIONES
    DO
    BEGIN
      IF (UPPER(:TIPO_RESGISTRO) IN ('O', 'E')) THEN
        ACCION = 'Salida';
      ELSE
      BEGIN
        ACCION = 'Entrada';
        HORAS_PERIODO = 0;
      END
      RESULTADO = 1;
      MENSAJE_ERROR = NULL;
      SUSPEND;
    END
  END
  ELSE
  BEGIN
    /* Usuarios de la lista, uno por uno (usa IDX_REGISTRO_HORARIOZ) */
    FOR
      SELECT DISTINCT CAST(TRIM(L.PART) AS INTEGER)
      FROM SPLIT_STRING(:P_LISTA_USUARIOS, ',') L
      WHERE TRIM(L.PART) SIMILAR TO '[0-9]{1,9}'
      ORDER BY 1
      INTO :V_COD_USUARIO
    DO
    BEGIN
      FOR
        SELECT R.COD_USUARIO, U.ALIAS, R.TIPO_RESGISTRO, R.FECHA, R.PERIODO, R.HORAS_PERIODO,
               (SELECT FIRST 1 S.NOMBRE FROM SUCURSALES S
                 WHERE S.LEGAJO_EXTERNO = CAST(R.LOCATION_ID AS VARCHAR(20))),
               R.FRANJA_HORARIA, R.TIPO_MARCACION, R.OBSERVACIONES
        FROM REGISTRO_HORARIO R
        INNER JOIN USUARIOS U ON U.COD_USUARIO = R.COD_USUARIO
        WHERE R.COD_USUARIO = :V_COD_USUARIO
          AND R.FECHA >= :P_FECHA_DESDE
          AND R.FECHA < :V_FECHA_HASTA_EXCL
        ORDER BY R.FECHA
        INTO :COD_USUARIO, :NOMBRE, :TIPO_RESGISTRO, :FECHA_HORA, :PERIODO, :HORAS_PERIODO,
             :SUCURSAL, :FRANJA_HORARIA, :TIPO_MARCACION, :OBSERVACIONES
      DO
      BEGIN
        IF (UPPER(:TIPO_RESGISTRO) IN ('O', 'E')) THEN
          ACCION = 'Salida';
        ELSE
        BEGIN
          ACCION = 'Entrada';
          HORAS_PERIODO = 0;
        END
        RESULTADO = 1;
        MENSAJE_ERROR = NULL;
        SUSPEND;
      END
    END
  END
END^

SET TERM ; ^
