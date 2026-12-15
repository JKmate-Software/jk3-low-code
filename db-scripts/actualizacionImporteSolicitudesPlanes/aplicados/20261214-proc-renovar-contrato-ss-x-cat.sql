-- Change: dm-ticket-75717-extension-descuentos-renovacion-masiva | Task: 2.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- =====================================================================================================
-- Change OpenSpec: dm-ticket-75717-extension-descuentos-renovacion-masiva | Tarea JKmate #7223 | Ticket JKmate #75717 (Plenitud)
-- Script 4 de 5. CREATE OR ALTER de objeto EXISTENTE: PROC_RENOVAR_CONTRATO_SS_X_CAT.
-- Cambia la firma en DESARROLLO: de 1 parámetro (COD_CATEGORIA) a 3 (+ COD_USUARIO, COD_CAT_MENSAJE),
-- y llama a PROC_RENOVAR_CONTRATO_SS_USU en vez de PROC_RENOVAR_CONTRATO_SS.
-- Copia sin cambios de plenitud-test (fuente leído el 2026-12-14). Único consumidor:
-- PROC_GRABAR_ACTPREMAS_SS, que se recompila con la llamada de 3 parámetros en el script 5.
-- Requiere PROC_RENOVAR_CONTRATO_SS_USU (script 3).
-- Rollback: rollback/proc-renovar-contrato-ss-x-cat-rollback.sql (aplicar después del rollback del script 5).
-- =====================================================================================================

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_RENOVAR_CONTRATO_SS_X_CAT (
    COD_CATEGORIA INTEGER,
    COD_USUARIO INTEGER,
    COD_CAT_MENSAJE INTEGER
)
AS
DECLARE VARIABLE COD_CONTRATO_SS INTEGER;

BEGIN

  COD_CONTRATO_SS = NULL;

  SELECT C.COD_CONTRATO_SS
  FROM CONTRATOS_SS C
  INNER JOIN PLANTILLAS_CUOTAS_PERIODICAS PL ON PL.COD_PLANTILLA_CUOTA_PERIODICA = C.COD_PLANTILLA_CUOTA_PERIODICA
  INNER JOIN CAT_CUOTAS_PERIODICAS CC ON CC.COD_CAT_CUOTA_PERIODICA = PL.COD_CAT_CUOTA_PERIODICA
  WHERE CC.COD_CAT_CUOTA_PERIODICA = :COD_CATEGORIA
  INTO :COD_CONTRATO_SS;

  IF (:COD_CONTRATO_SS>0) THEN
  BEGIN
    EXECUTE PROCEDURE PROC_RENOVAR_CONTRATO_SS_USU(:COD_CONTRATO_SS, :COD_USUARIO, :COD_CAT_MENSAJE);
  END

END^

SET TERM ; ^
