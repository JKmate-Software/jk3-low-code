-- Change: amo-modificar-cartola-columna-saldo | Task: 6.3 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-04
-- Change: amo-modificar-cartola-columna-saldo | Tarea JKmate #6616
-- Crea PROC_ELIMINAR_CARTOLA_BANCOS, que usa el webservice existente PROC_ELIMINAR_CARTOLA_BANCOS (112391093,
-- parámetro COD_CONCILIACION_BANCARIA) desde el botón Eliminar Todo de abm/ModificarCartola.
-- Hoy no existe en DESARROLLO. No se pudo verificar si existe en la base del cliente:
-- comparar antes de desplegar.
-- Inverso: DROP PROCEDURE PROC_ELIMINAR_CARTOLA_BANCOS;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ELIMINAR_CARTOLA_BANCOS (
    COD_CONCILIACION_BANCARIA INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_ELIMINAR_CARTOLA_BANCOS
  Descripción: Elimina todas las cartolas (CARTOLAS_BANCOS) de una conciliación bancaria y sus
               vínculos de conciliación (CARTOLAS_BANCOS_DET_CONCILIA). Si alguna cartola está
               vinculada a un archivo procesado (CARTOLAS_BANCOS_ARCHIVOS), no elimina nada.
               No modifica DET_CONCILIACIONES_BANCARIAS ni CARTOLAS_BANCOS_ARCHIVOS.
               RESULTADO 1 = eliminadas, 0 = no eliminadas (motivo en MENSAJE_ERROR).
  Última modificación: 2026-11-04 - creación (tarea #6616).
*/
DECLARE VARIABLE VAR_CANT_ARCHIVOS INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (:COD_CONCILIACION_BANCARIA IS NULL) THEN
    MENSAJE_ERROR = 'Debe seleccionar una conciliación.';
  ELSE
  BEGIN
    SELECT COUNT(DISTINCT CA.COD_CARTOLA_BANCO)
    FROM CARTOLAS_BANCOS C
    INNER JOIN CARTOLAS_BANCOS_ARCHIVOS CA ON CA.COD_CARTOLA_BANCO = C.COD_CARTOLA_BANCO
    WHERE C.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_BANCARIA
    INTO :VAR_CANT_ARCHIVOS;

    IF (:VAR_CANT_ARCHIVOS > 0) THEN
      MENSAJE_ERROR = 'No se eliminó ninguna cartola: ' || :VAR_CANT_ARCHIVOS ||
                      ' cartola(s) de la conciliación están vinculadas a archivos procesados.';
    ELSE
    BEGIN
      DELETE FROM CARTOLAS_BANCOS_DET_CONCILIA CD
      WHERE CD.COD_CARTOLA_BANCO IN (SELECT C.COD_CARTOLA_BANCO
                                     FROM CARTOLAS_BANCOS C
                                     WHERE C.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_BANCARIA);

      DELETE FROM CARTOLAS_BANCOS C
      WHERE C.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_BANCARIA;

      RESULTADO = 1;
    END
  END

  SUSPEND;
END^

SET TERM ; ^
