-- Change: rg-caps-hc-eliminar-adjuntos | Task: 2.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- Base destino: DESARROLLO. Alinea ARCHIVOS_INFORMES_H_C con la base de CAPS (testing-caps), donde
--   existe COD_INFORME_H_C T_CLAVE_UNICA con la FK FK_ARCHIVOS_INFORMES_H_C a
--   INFORMES_HIST_CLINICAS (COD_INFORME_H_C), reglas NO ACTION. La usa PROC_GET_INFORMES_ADJUNTOS_HC
--   para traer el tipo y la fecha del informe asociado.
-- Cambio sobre tabla existente (agrega una columna nula y una FK): inverso en
--   rollback/00b-archivos-informes-hc-cod-informe-rollback.sql.
-- Idempotente: la columna y la FK se agregan solo si no existen.
-- Son dos sentencias: la FK va en un bloque aparte para que la columna ya este confirmada.

SET TERM ^ ;

EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS (SELECT 1 FROM RDB$RELATION_FIELDS
                  WHERE RDB$RELATION_NAME = 'ARCHIVOS_INFORMES_H_C' AND RDB$FIELD_NAME = 'COD_INFORME_H_C')) THEN
    EXECUTE STATEMENT 'ALTER TABLE ARCHIVOS_INFORMES_H_C ADD COD_INFORME_H_C T_CLAVE_UNICA';
END^

EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS (SELECT 1 FROM RDB$RELATION_CONSTRAINTS
                  WHERE RDB$CONSTRAINT_NAME = 'FK_ARCHIVOS_INFORMES_H_C')) THEN
    EXECUTE STATEMENT 'ALTER TABLE ARCHIVOS_INFORMES_H_C ADD CONSTRAINT FK_ARCHIVOS_INFORMES_H_C '
                   || 'FOREIGN KEY (COD_INFORME_H_C) REFERENCES INFORMES_HIST_CLINICAS (COD_INFORME_H_C)';
END^

SET TERM ; ^
