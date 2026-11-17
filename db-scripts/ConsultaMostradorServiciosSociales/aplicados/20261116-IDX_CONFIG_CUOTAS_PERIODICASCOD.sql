-- Change: dm-ticket-75388-busqueda-codigo-externo-2 | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-16
-- Crea el índice sobre CONFIG_CUOTAS_PERIODICAS.CODIGO solo si la tabla no tiene ya un índice
-- cuyo primer segmento sea CODIGO. Plenitud México ya lo tiene (IDX_CONFIG_CUOTAS_PERIODICASCOD);
-- DESARROLLO no. Es idempotente: si el índice existe, no hace nada.
-- Inverso: DROP INDEX IDX_CONFIG_CUOTAS_PERIODICASCOD;
--          (solo si lo creó este script: verificar antes que no existía)

SET TERM ^ ;

EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS (
        SELECT 1
        FROM RDB$INDICES I
        INNER JOIN RDB$INDEX_SEGMENTS S ON S.RDB$INDEX_NAME = I.RDB$INDEX_NAME
        WHERE I.RDB$RELATION_NAME = 'CONFIG_CUOTAS_PERIODICAS'
          AND S.RDB$FIELD_NAME = 'CODIGO'
          AND S.RDB$FIELD_POSITION = 0)) THEN
    EXECUTE STATEMENT 'CREATE INDEX IDX_CONFIG_CUOTAS_PERIODICASCOD ON CONFIG_CUOTAS_PERIODICAS (CODIGO)';
END^

SET TERM ; ^
