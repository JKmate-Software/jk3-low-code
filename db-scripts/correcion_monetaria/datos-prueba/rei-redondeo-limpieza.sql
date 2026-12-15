-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/amo-redondear-asiento-rei-indexar-mes
-- Limpieza: idempotente: reejecutable
/*
  Deshace rei-redondeo-escenario.sql: borra el asiento de prueba 'PRUEBA REI REDONDEO 6429', el
  asiento R.E.I. generado al probar GRABA = 1 para 9/2024 (fecha 31/10/2024, empresa 23) y los
  DET_INDICES 9/2024 y 10/2024 de los indices 3 y 4.
*/

SET TERM ^ ;

EXECUTE BLOCK AS
BEGIN
  DELETE FROM DET_ASIENTOS WHERE COD_ASIENTO IN (
    SELECT A.COD_ASIENTO FROM ASIENTOS A
    WHERE (A.DESCRIPCION = 'PRUEBA REI REDONDEO 6429')
       OR (A.ES_AJUSTE = 1 AND A.FECHA = '2024-10-31' AND A.COD_EMPRESA = 23
           AND A.DESCRIPCION = 'R.E.I. MES: 9/2024'));
  DELETE FROM ASIENTOS A
  WHERE (A.DESCRIPCION = 'PRUEBA REI REDONDEO 6429')
     OR (A.ES_AJUSTE = 1 AND A.FECHA = '2024-10-31' AND A.COD_EMPRESA = 23
         AND A.DESCRIPCION = 'R.E.I. MES: 9/2024');
  DELETE FROM DET_INDICES WHERE COD_INDICE IN (3, 4) AND ANIO = 2024 AND MES IN (9, 10);
END^

SET TERM ; ^
