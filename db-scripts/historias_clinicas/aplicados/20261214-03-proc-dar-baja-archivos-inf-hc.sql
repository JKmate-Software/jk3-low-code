-- Change: rg-caps-hc-eliminar-adjuntos | Task: 2.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- Base destino: DESARROLLO (alta: el SP no existe en DESARROLLO, solo en CAPS). El mismo cuerpo se
--   aplica a mano en CAPS con otras-bases/caps-informes-adjuntos.sql.
-- Cambios respecto de la version de CAPS: valida parametros, usuario existente y no medico
--   (USUARIOS.COD_MEDICO nulo o 0), archivo existente y no eliminado; la salida pasa de
--   RESULTADO/MENSAJE VARCHAR(50) al contrato RESULTADO/MENSAJE_ERROR VARCHAR(500). Sin consumidores.
-- Inverso en DESARROLLO: DROP PROCEDURE PROC_DAR_BAJA_ARCHIVOS_INF_HC;
-- Requiere: pendientes/00-archivos-informes-hc-columnas-baja.sql y 01-tr-archivos-informes-hc-baja.sql.

SET TERM ^ ;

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
