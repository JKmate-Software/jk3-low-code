-- Change: fl-manuales-onboarding
-- SPs nuevos para "Mis Manuales" y la grilla de modulos del ABM "Manuales" (ver design.md).
-- Todos publicos, contrato RESULTADO/MENSAJE_ERROR.

SET TERM ^ ;

-- =====================================================================================
-- Nombre: PROC_GET_MANUALES_USUARIO
-- Descripcion: dado un usuario, devuelve manuales/modulos/ayudas visibles con su estado
--   de completado y el % de avance por modulo y por manual, aplicando la semantica de
--   MANUALES.ALCANCE (U = progreso por usuario, E = completo para todos si algun usuario
--   completo el 100%). Puentea COD_AYUDA_ASISTIDA_JK3 portable (MODULOS_AYUDAS) contra la
--   PK local (PROGRESO_AYUDA) via AYUDAS_ASISTIDAS_JK3, ver design.md > Decisions.
-- Ultima modificacion: 2026-09-15
-- =====================================================================================
CREATE OR ALTER PROCEDURE PROC_GET_MANUALES_USUARIO (
    I_COD_USUARIO INTEGER
)
RETURNS (
    COD_MANUAL INTEGER,
    NOMBRE_MANUAL VARCHAR(100),
    ALCANCE CHAR(1),
    ORDEN_MODULO INTEGER,
    COD_MODULO INTEGER,
    NOMBRE_MODULO VARCHAR(100),
    ORDEN_AYUDA INTEGER,
    COD_AYUDA_ASISTIDA_JK3 INTEGER,
    NOMBRE_AYUDA VARCHAR(100),
    COMPLETADO SMALLINT,
    PORC_MODULO NUMERIC(5, 2),
    PORC_MANUAL NUMERIC(5, 2),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(200)
)
AS
BEGIN
  RESULTADO = 0;
  IF (:I_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el usuario';
    SUSPEND;
    EXIT;
  END
  RESULTADO = 1;

  FOR
    SELECT
      Q.COD_MANUAL, Q.NOMBRE_MANUAL, Q.ALCANCE, Q.ORDEN_MODULO, Q.COD_MODULO, Q.NOMBRE_MODULO,
      Q.ORDEN_AYUDA, Q.COD_AYUDA_ASISTIDA_JK3, Q.NOMBRE_AYUDA, Q.COMPLETADO,
      CAST(100.0 * SUM(Q.COMPLETADO) OVER (PARTITION BY Q.COD_MANUAL, Q.COD_MODULO)
           / COUNT(*) OVER (PARTITION BY Q.COD_MANUAL, Q.COD_MODULO) AS NUMERIC(5, 2)),
      CAST(100.0 * SUM(Q.COMPLETADO) OVER (PARTITION BY Q.COD_MANUAL)
           / COUNT(*) OVER (PARTITION BY Q.COD_MANUAL) AS NUMERIC(5, 2))
    FROM (
      SELECT
        M.COD_MANUAL, M.NOMBRE AS NOMBRE_MANUAL, M.ALCANCE,
        MM.ORDEN AS ORDEN_MODULO, MOD.COD_MODULO, MOD.NOMBRE AS NOMBRE_MODULO,
        MA.ORDEN AS ORDEN_AYUDA, A.COD_AYUDA_ASISTIDA_JK3, A.NOMBRE AS NOMBRE_AYUDA,
        CASE
          WHEN M.ALCANCE = 'E' THEN
            (CASE WHEN EXISTS (
              SELECT 1 FROM PROGRESO_AYUDA PA
              WHERE PA.COD_AYUDA_ASISTIDA_JK3 = A.COD_AYUDA_ASISTIDA_JK3_COD
                AND PA.COMPLETADO = 1
            ) THEN 1 ELSE 0 END)
          ELSE
            (CASE WHEN EXISTS (
              SELECT 1 FROM PROGRESO_AYUDA PA
              WHERE PA.COD_AYUDA_ASISTIDA_JK3 = A.COD_AYUDA_ASISTIDA_JK3_COD
                AND PA.COD_USUARIO = :I_COD_USUARIO
                AND PA.COMPLETADO = 1
            ) THEN 1 ELSE 0 END)
        END AS COMPLETADO
      FROM MANUALES M
      INNER JOIN MANUALES_MODULOS MM ON MM.COD_MANUAL = M.COD_MANUAL
      INNER JOIN MODULOS_DE_MANUALES MOD ON MOD.COD_MODULO = MM.COD_MODULO
      INNER JOIN MODULOS_AYUDAS MA ON MA.COD_MODULO = MOD.COD_MODULO
      INNER JOIN AYUDAS_ASISTIDAS_JK3 A ON A.COD_AYUDA_ASISTIDA_JK3 = MA.COD_AYUDA_ASISTIDA_JK3
      WHERE A.ACTIVO = 1
    ) Q
    ORDER BY Q.COD_MANUAL, Q.ORDEN_MODULO, Q.ORDEN_AYUDA
    INTO
      :COD_MANUAL, :NOMBRE_MANUAL, :ALCANCE, :ORDEN_MODULO, :COD_MODULO, :NOMBRE_MODULO,
      :ORDEN_AYUDA, :COD_AYUDA_ASISTIDA_JK3, :NOMBRE_AYUDA, :COMPLETADO, :PORC_MODULO, :PORC_MANUAL
  DO
    SUSPEND;
END
^

-- =====================================================================================
-- Nombre: PROC_INS_PROGRESO_AYUDA
-- Descripcion: marca como completada una ayuda asistida para un usuario (upsert de
--   PROGRESO_AYUDA). Recibe el codigo PORTABLE de la ayuda (COD_AYUDA_ASISTIDA_JK3, lo que
--   entrega el motor de ayuda asistida en workspace/ayudasasistidas.js al terminar el tour,
--   ver tasks.md 1.1) y lo traduce a la PK local antes del upsert.
-- Ultima modificacion: 2026-09-15
-- =====================================================================================
CREATE OR ALTER PROCEDURE PROC_INS_PROGRESO_AYUDA (
    I_COD_USUARIO INTEGER,
    I_COD_AYUDA_ASISTIDA_JK3 INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(200)
)
AS
DECLARE VARIABLE V_COD_AYUDA_LOCAL INTEGER;
BEGIN
  RESULTADO = 0;
  IF (:I_COD_USUARIO IS NULL OR :I_COD_AYUDA_ASISTIDA_JK3 IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan parametros obligatorios';
    SUSPEND;
    EXIT;
  END

  SELECT A.COD_AYUDA_ASISTIDA_JK3_COD
  FROM AYUDAS_ASISTIDAS_JK3 A
  WHERE A.COD_AYUDA_ASISTIDA_JK3 = :I_COD_AYUDA_ASISTIDA_JK3
  INTO :V_COD_AYUDA_LOCAL;

  IF (:V_COD_AYUDA_LOCAL IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No se encontro la ayuda asistida indicada';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS (
    SELECT 1 FROM PROGRESO_AYUDA PA
    WHERE PA.COD_USUARIO = :I_COD_USUARIO AND PA.COD_AYUDA_ASISTIDA_JK3 = :V_COD_AYUDA_LOCAL
  )) THEN
  BEGIN
    UPDATE PROGRESO_AYUDA
    SET COMPLETADO = 1, FECHA_COMPLETADO = CURRENT_DATE
    WHERE COD_USUARIO = :I_COD_USUARIO AND COD_AYUDA_ASISTIDA_JK3 = :V_COD_AYUDA_LOCAL;
  END
  ELSE
  BEGIN
    INSERT INTO PROGRESO_AYUDA (COD_USUARIO, COD_AYUDA_ASISTIDA_JK3, COMPLETADO, FECHA_COMPLETADO)
    VALUES (:I_COD_USUARIO, :V_COD_AYUDA_LOCAL, 1, CURRENT_DATE);
  END

  RESULTADO = 1;
  SUSPEND;
END
^

-- =====================================================================================
-- Nombre: PROC_LIST_MODULOS_MANUAL
-- Descripcion: lista los modulos vinculados a un manual (MANUALES_MODULOS), ordenados por
--   ORDEN. Backing de la grilla hija en el ABM "Manuales".
-- Ultima modificacion: 2026-09-15
-- =====================================================================================
CREATE OR ALTER PROCEDURE PROC_LIST_MODULOS_MANUAL (
    I_COD_MANUAL INTEGER
)
RETURNS (
    COD_MODULO INTEGER,
    NOMBRE_MODULO VARCHAR(100),
    ORDEN INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(200)
)
AS
BEGIN
  RESULTADO = 0;
  IF (:I_COD_MANUAL IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el manual';
    SUSPEND;
    EXIT;
  END
  RESULTADO = 1;

  FOR
    SELECT MM.COD_MODULO, MOD.NOMBRE, MM.ORDEN
    FROM MANUALES_MODULOS MM
    INNER JOIN MODULOS_DE_MANUALES MOD ON MOD.COD_MODULO = MM.COD_MODULO
    WHERE MM.COD_MANUAL = :I_COD_MANUAL
    ORDER BY MM.ORDEN
    INTO :COD_MODULO, :NOMBRE_MODULO, :ORDEN
  DO
    SUSPEND;
END
^

-- =====================================================================================
-- Nombre: PROC_INS_MANUALES_MODULOS
-- Descripcion: vincula un modulo a un manual (alta en MANUALES_MODULOS). Rechaza el alta
--   si el vinculo ya existe (PK compuesta COD_MANUAL/COD_MODULO). La edicion de ORDEN sobre
--   un vinculo ya existente NO pasa por este SP -- ver design.md (columna de grilla editable
--   directo).
-- Ultima modificacion: 2026-09-15
-- =====================================================================================
CREATE OR ALTER PROCEDURE PROC_INS_MANUALES_MODULOS (
    I_COD_MANUAL INTEGER,
    I_COD_MODULO INTEGER,
    I_ORDEN INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(200)
)
AS
BEGIN
  RESULTADO = 0;
  IF (:I_COD_MANUAL IS NULL OR :I_COD_MODULO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan parametros obligatorios';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS (
    SELECT 1 FROM MANUALES_MODULOS WHERE COD_MANUAL = :I_COD_MANUAL AND COD_MODULO = :I_COD_MODULO
  )) THEN
  BEGIN
    MENSAJE_ERROR = 'El modulo ya esta vinculado a este manual';
    SUSPEND;
    EXIT;
  END

  INSERT INTO MANUALES_MODULOS (COD_MANUAL, COD_MODULO, ORDEN)
  VALUES (:I_COD_MANUAL, :I_COD_MODULO, COALESCE(:I_ORDEN, 0));

  RESULTADO = 1;
  SUSPEND;
END
^

-- =====================================================================================
-- Nombre: PROC_DEL_MANUALES_MODULOS
-- Descripcion: quita el vinculo entre un modulo y un manual (baja en MANUALES_MODULOS).
-- Ultima modificacion: 2026-09-15
-- =====================================================================================
CREATE OR ALTER PROCEDURE PROC_DEL_MANUALES_MODULOS (
    I_COD_MANUAL INTEGER,
    I_COD_MODULO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(200)
)
AS
BEGIN
  RESULTADO = 0;
  IF (:I_COD_MANUAL IS NULL OR :I_COD_MODULO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan parametros obligatorios';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (
    SELECT 1 FROM MANUALES_MODULOS WHERE COD_MANUAL = :I_COD_MANUAL AND COD_MODULO = :I_COD_MODULO
  )) THEN
  BEGIN
    MENSAJE_ERROR = 'El vinculo no existe';
    SUSPEND;
    EXIT;
  END

  DELETE FROM MANUALES_MODULOS WHERE COD_MANUAL = :I_COD_MANUAL AND COD_MODULO = :I_COD_MODULO;

  RESULTADO = 1;
  SUSPEND;
END
^

SET TERM ; ^
