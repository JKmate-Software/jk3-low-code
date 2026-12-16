-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/rg-ticket-75293-administrador-asientos-personal
-- Limpieza: idempotente: reejecutable
--
-- Deshace 01-fixtures-asientos-personal.sql y 02-periodo-cerrado-prueba.sql: borra los asientos de
-- módulos generados durante la prueba en los dos períodos (antes verificar que ninguno quedó
-- contabilizado: SELECT ... WHERE COD_ASIENTO_CONTABLE IS NOT NULL), el período cerrado de prueba,
-- los asientos modelo 900001/900002 y devuelve los períodos a su estado previo (NULL / NULL).

DELETE FROM ASIENTOS_MODULOS A
WHERE A.MODULO = 'MOD_PERSON'
  AND A.COD_ASIENTO_CONTABLE IS NULL
  AND A.COD_LIQUIDACION IN (SELECT L.COD_LIQUIDACION FROM LIQUIDACIONES L
                            WHERE L.COD_PERIODO IN (1073741827, 1073741828));

DELETE FROM PERIODOS_CERRADOS WHERE COD_PERIODO_CERRADO = 900001;

UPDATE PERIODOS_LIQUIDACIONES
SET COD_TIPO_COMPROBANTE = NULL, COD_ASIENTO_ASOCIADO = NULL
WHERE COD_PERIODO IN (1073741827, 1073741828);

DELETE FROM DET_ASIENTOS_MODELOS_MODULOS WHERE COD_ASIENTO_MODELO IN (900001, 900002);

DELETE FROM ASIENTOS_MODELOS_MODULOS WHERE COD_ASIENTO_MODELO IN (900001, 900002);
