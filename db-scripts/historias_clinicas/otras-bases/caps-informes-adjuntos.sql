-- Change: rg-caps-hc-eliminar-adjuntos | Task: 5.1
-- Base destino: CAPS (testing-caps y despues produccion de CAPS), A MANO por el desarrollador
--   (IBExpert/isql), fuera del flujo pendientes/ -> aplicados/. El agente no lo ejecuta.
-- Que hace: CREATE OR ALTER de PROC_GET_INFORMES_ADJUNTOS_HC (agrega COD_ARCHIVO_INFORME_H_C y limpia
--   el tipo de informe por fila) y de PROC_DAR_BAJA_ARCHIVOS_INF_HC (validaciones de usuario no medico
--   y de archivo, contrato RESULTADO/MENSAJE_ERROR). Cuerpos identicos a
--   pendientes/02-proc-get-informes-adjuntos-hc.sql y pendientes/03-proc-dar-baja-archivos-inf-hc.sql.
-- En CAPS ya existen las columnas de baja de ARCHIVOS_INFORMES_H_C y el trigger
--   TR_ARCHIVOS_INFORMES_H_C_BI_UPD: no se tocan.
-- Reversion: rollback/caps-informes-adjuntos-rollback.sql (cuerpos previos de testing-caps).

-- 1. Control previo. Tiene que devolver 3 filas (ELIMINADO, COD_USUARIO_ELIMINA, FECHA_HORA_ELIMINA)
--    y la segunda consulta, 1 fila con TR_ARCHIVOS_INFORMES_H_C_BI_UPD activo. Si falta algo: NO seguir.
SELECT TRIM(RDB$FIELD_NAME) AS CAMPO
FROM RDB$RELATION_FIELDS
WHERE RDB$RELATION_NAME = 'ARCHIVOS_INFORMES_H_C'
  AND RDB$FIELD_NAME IN ('ELIMINADO', 'COD_USUARIO_ELIMINA', 'FECHA_HORA_ELIMINA');

SELECT TRIM(RDB$TRIGGER_NAME) AS TRIGGER_NOMBRE, RDB$TRIGGER_INACTIVE AS INACTIVO
FROM RDB$TRIGGERS
WHERE RDB$TRIGGER_NAME = 'TR_ARCHIVOS_INFORMES_H_C_BI_UPD';

-- 2. Procedures.
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_INFORMES_ADJUNTOS_HC (
    COD_CLIENTE_ENTRA INTEGER
)
RETURNS (
    RUTA                    VARCHAR(200),
    DESCRIPCION             BLOB SUB_TYPE 1,
    RUTA_REAL               VARCHAR(200),
    COD_TIPO_INFORME        INTEGER,
    TIPO_INFORME            VARCHAR(50),
    COD_INFORME_H_C         INTEGER,
    COD_USUARIO             INTEGER,
    COD_PROVEEDOR           INTEGER,
    TITULO                  VARCHAR(100),
    FECHA_INFORME           DATE,
    COD_ARCHIVO_INFORME_H_C INTEGER
)
AS
/*
  Nombre: PROC_GET_INFORMES_ADJUNTOS_HC
  Descripcion: Lista los archivos adjuntos (estudios) activos del cliente, con el tipo y la fecha del
               informe de historia clinica asociado si lo tiene. Excluye los dados de baja
               (ELIMINADO = 1). Lo usa el webservice getInformesAdjuntosXClientes.
  Ultima modificacion: 2026-12-14 - change rg-caps-hc-eliminar-adjuntos: agrega
               COD_ARCHIVO_INFORME_H_C y limpia tipo de informe por fila.
*/
BEGIN
  FOR
      SELECT A.RUTA,
             A.DESCRIPCION,
             A.RUTA_REAL, A.TITULO,
             A.COD_INFORME_H_C, A.COD_USUARIO, A.COD_PROVEEDOR, A.FECHA_CARGA,
             A.COD_ARCHIVO_INFORME_H_C
      FROM ARCHIVOS_INFORMES_H_C A
      WHERE A.COD_CLIENTE = :COD_CLIENTE_ENTRA
        AND COALESCE(A.ELIMINADO, 0) = 0
      INTO :RUTA, :DESCRIPCION, :RUTA_REAL, :TITULO, :COD_INFORME_H_C, :COD_USUARIO,
           :COD_PROVEEDOR, :FECHA_INFORME, :COD_ARCHIVO_INFORME_H_C
  DO
  BEGIN
    COD_TIPO_INFORME = NULL;
    TIPO_INFORME = NULL;

    SELECT I.COD_TIPO_INFORME, T.DESCRIPCION, I.FECHA
    FROM INFORMES_HIST_CLINICAS I
    INNER JOIN TIPOS_INFORMES_H_C T ON T.COD_TIPO_INFORME = I.COD_TIPO_INFORME
    WHERE I.COD_INFORME_H_C = :COD_INFORME_H_C
    INTO :COD_TIPO_INFORME, :TIPO_INFORME, :FECHA_INFORME;

    SUSPEND;
  END
END^

CREATE OR ALTER PROCEDURE PROC_DAR_BAJA_ARCHIVOS_INF_HC (
    PCOD_ARCHIVO_INFORME_H_C INTEGER,
    PCOD_USUARIO             INTEGER
)
RETURNS (
    RESULTADO     SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_DAR_BAJA_ARCHIVOS_INF_HC
  Descripcion: Baja logica de un archivo adjunto (estudio) del paciente: ELIMINADO = 1 y
               COD_USUARIO_ELIMINA; FECHA_HORA_ELIMINA la completa TR_ARCHIVOS_INFORMES_H_C_BI_UPD.
               No borra el registro ni el archivo fisico. Solo puede darla un usuario que no es
               medico (USUARIOS.COD_MEDICO nulo o 0). Validaciones de negocio con RESULTADO = 0;
               los errores de la base se propagan.
  Ultima modificacion: 2026-12-14 - change rg-caps-hc-eliminar-adjuntos: validaciones y contrato
               RESULTADO/MENSAJE_ERROR.
*/
DECLARE VARIABLE V_EXISTE_USUARIO SMALLINT;
DECLARE VARIABLE V_COD_MEDICO INTEGER;
DECLARE VARIABLE V_EXISTE_ARCHIVO SMALLINT;
DECLARE VARIABLE V_ELIMINADO SMALLINT;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (PCOD_ARCHIVO_INFORME_H_C IS NULL OR PCOD_USUARIO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Faltan parametros: PCOD_ARCHIVO_INFORME_H_C y PCOD_USUARIO son obligatorios.';
    SUSPEND;
    EXIT;
  END

  V_EXISTE_USUARIO = 0;
  V_COD_MEDICO = NULL;
  SELECT 1, U.COD_MEDICO
  FROM USUARIOS U
  WHERE U.COD_USUARIO = :PCOD_USUARIO
  INTO :V_EXISTE_USUARIO, :V_COD_MEDICO;

  IF (V_EXISTE_USUARIO = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El usuario ' || PCOD_USUARIO || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(V_COD_MEDICO, 0) <> 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Solo un usuario administrativo (no médico) puede eliminar estudios del paciente.';
    SUSPEND;
    EXIT;
  END

  V_EXISTE_ARCHIVO = 0;
  V_ELIMINADO = 0;
  SELECT 1, COALESCE(A.ELIMINADO, 0)
  FROM ARCHIVOS_INFORMES_H_C A
  WHERE A.COD_ARCHIVO_INFORME_H_C = :PCOD_ARCHIVO_INFORME_H_C
  INTO :V_EXISTE_ARCHIVO, :V_ELIMINADO;

  IF (V_EXISTE_ARCHIVO = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El archivo ' || PCOD_ARCHIVO_INFORME_H_C || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF (V_ELIMINADO = 1) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El archivo ya fue eliminado.';
    SUSPEND;
    EXIT;
  END

  UPDATE ARCHIVOS_INFORMES_H_C HC
  SET HC.ELIMINADO = 1,
      HC.COD_USUARIO_ELIMINA = :PCOD_USUARIO
  WHERE HC.COD_ARCHIVO_INFORME_H_C = :PCOD_ARCHIVO_INFORME_H_C;

  SUSPEND;
END^

SET TERM ; ^

-- 3. Verificacion. Tiene que devolver las filas activas del paciente con COD_ARCHIVO_INFORME_H_C
--    cargado (reemplazar :COD_CLIENTE por un paciente con estudios).
-- SELECT COD_ARCHIVO_INFORME_H_C, TITULO, TIPO_INFORME, FECHA_INFORME
-- FROM PROC_GET_INFORMES_ADJUNTOS_HC(:COD_CLIENTE);
