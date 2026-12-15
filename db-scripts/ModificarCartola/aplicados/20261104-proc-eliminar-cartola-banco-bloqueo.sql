-- Change: amo-modificar-cartola-columna-saldo | Task: 6.2 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-04
-- Change: amo-modificar-cartola-columna-saldo | Tarea JKmate #6616
-- PROC_ELIMINAR_CARTOLA_BANCO pasa a ser selectable (SUSPEND), porque el webservice 111121192 le hace
-- SELECT *. Devuelve RESULTADO/MENSAJE_ERROR y no borra si la cartola está conciliada
-- (CARTOLAS_BANCOS_DET_CONCILIA) o vinculada a un archivo procesado (CARTOLAS_BANCOS_ARCHIVOS).
-- Destructivo (CREATE OR ALTER de un SP existente): respaldo en
-- rollback/proc-eliminar-cartola-banco-bloqueo-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ELIMINAR_CARTOLA_BANCO (
    COD_CARTOLA_BANCO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_ELIMINAR_CARTOLA_BANCO
  Descripción: Elimina una cartola (CARTOLAS_BANCOS) desde abm/ModificarCartola. No la elimina si
               está conciliada (CARTOLAS_BANCOS_DET_CONCILIA) o vinculada a un archivo procesado
               (CARTOLAS_BANCOS_ARCHIVOS). RESULTADO 1 = eliminada, 0 = no eliminada (motivo en
               MENSAJE_ERROR).
  Última modificación: 2026-11-04 - SUSPEND, MENSAJE_ERROR y bloqueos (tarea #6616).
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (:COD_CARTOLA_BANCO IS NULL) THEN
    MENSAJE_ERROR = 'Debe indicar la cartola a eliminar.';
  ELSE IF (EXISTS (SELECT 1
                   FROM CARTOLAS_BANCOS_DET_CONCILIA CD
                   WHERE CD.COD_CARTOLA_BANCO = :COD_CARTOLA_BANCO)) THEN
    MENSAJE_ERROR = 'La cartola está conciliada y no se puede eliminar.';
  ELSE IF (EXISTS (SELECT 1
                   FROM CARTOLAS_BANCOS_ARCHIVOS CA
                   WHERE CA.COD_CARTOLA_BANCO = :COD_CARTOLA_BANCO)) THEN
    MENSAJE_ERROR = 'La cartola está vinculada a un archivo procesado y no se puede eliminar.';
  ELSE
  BEGIN
    DELETE FROM CARTOLAS_BANCOS C
    WHERE C.COD_CARTOLA_BANCO = :COD_CARTOLA_BANCO;

    RESULTADO = 1;
  END

  SUSPEND;
END^

SET TERM ; ^
