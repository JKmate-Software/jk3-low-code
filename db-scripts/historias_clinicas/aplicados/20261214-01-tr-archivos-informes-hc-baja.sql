-- Change: rg-caps-hc-eliminar-adjuntos | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- Base destino: DESARROLLO. Trigger nuevo en DESARROLLO, copia del que existe en CAPS (testing-caps):
--   al pasar ELIMINADO de 0/nulo a 1, completa FECHA_HORA_ELIMINA.
-- Inverso: DROP TRIGGER TR_ARCHIVOS_INFORMES_H_C_BI_UPD;
-- Requiere: pendientes/00-archivos-informes-hc-columnas-baja.sql aplicado.

SET TERM ^ ;

CREATE OR ALTER TRIGGER TR_ARCHIVOS_INFORMES_H_C_BI_UPD FOR ARCHIVOS_INFORMES_H_C
ACTIVE BEFORE UPDATE POSITION 0
AS
BEGIN
  IF ( (COALESCE(OLD.ELIMINADO, 0) = 0)  AND (NEW.ELIMINADO = 1) ) THEN
  BEGIN
    NEW.FECHA_HORA_ELIMINA = CURRENT_TIMESTAMP;
  END
END^

SET TERM ; ^
