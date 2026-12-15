-- Change: fl-control-retiro-obito | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-16
-- Nombre: PROC_UPD_RETIRO_SEPELIO
-- Descripcion: guardado final del control de retiro de obito sobre SERVICIO_SEPELIO: observaciones
--   del cuerpo (OBSERV_RETIRA, columna ya existente), imagen del cuerpo marcado, imagen de la firma
--   y aclaracion del familiar responsable (las 3 ultimas, columnas nuevas de este change - ver
--   alter-servicio-sepelio-imagenes-retiro.sql).
-- Ultima modificacion: 2026-11-16
-- Para deshacer: DROP PROCEDURE PROC_UPD_RETIRO_SEPELIO;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_UPD_RETIRO_SEPELIO (
    P_COD_SERVICIO_SEPELIO INTEGER,
    P_OBSERV_RETIRA BLOB SUB_TYPE TEXT,
    P_IMAGEN_MARCAS_CUERPO BLOB SUB_TYPE 0,
    P_IMAGEN_FIRMA_RETIRA BLOB SUB_TYPE 0,
    P_ACLARACION_RETIRA VARCHAR(100)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = '';

  UPDATE SERVICIO_SEPELIO
  SET OBSERV_RETIRA = :P_OBSERV_RETIRA,
      IMAGEN_MARCAS_CUERPO = :P_IMAGEN_MARCAS_CUERPO,
      IMAGEN_FIRMA_RETIRA = :P_IMAGEN_FIRMA_RETIRA,
      ACLARACION_RETIRA = :P_ACLARACION_RETIRA
  WHERE COD_SERVICIO_SEPELIO = :P_COD_SERVICIO_SEPELIO;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe el servicio de sepelio indicado.';
  END

  SUSPEND;
END^

SET TERM ; ^
