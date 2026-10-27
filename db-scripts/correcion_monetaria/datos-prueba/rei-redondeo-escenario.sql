-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/amo-redondear-asiento-rei-indexar-mes
-- Limpieza: db-scripts/correcion_monetaria/datos-prueba/rei-redondeo-limpieza.sql (idempotente: este
--   script empieza borrando lo que haya dejado una corrida anterior, asi que es reejecutable)
/*
  Objetivo: escenario donde el PROC_INDEXAR_MES anterior deja el asiento R.E.I. desbalanceado, para
  comparar la vista previa (GRABA = 0) antes y despues del cambio y probar GRABA = 1.

  - DET_INDICES para el mes a ajustar 9/2024 y el siguiente 10/2024:
      indice 4 (cuenta 1659, imputa 1660):       1.1 -> 1.2347  (coef. ~0.1224545)
      indice 3 (cuenta 1073742143, imputa 1654): 2   -> 2.3333  (coef. ~0.16665)
  - Un asiento comun (no ajuste) del 15/09/2024, empresa 23, ejercicio 49 (EJ 2024), que deja saldo
    DEUDOR en las dos cuentas indexadas: 1659 DEBE 2500.49, 1073742143 DEBE 1500.07, contra 1660.
  - Parametros a usar: FECHA cualquier dia de 10/2024 (ej. 2024-10-15), COD_DATO_EJERCICIO 49,
    COD_EMPRESA 23. No es el primer mes del ejercicio: no exige asiento de apertura. El asiento R.E.I.
    sale con fecha 31/10/2024 y descripcion 'R.E.I. MES: 9/2024'.
  - Esperado con los saldos actuales de DESARROLLO (1659 en 0 al 30/09/2024, con el asiento 96650
    presente; si ya se borro con borrar-asiento-ajuste-prueba-96650.sql, el saldo de 1659 cambia y los
    importes tambien, pero la verificacion del change no depende de importes fijos):
      sin redondear: 1659 = 306.1964  | 1073742143 = 249.9867  | total = 556.1830
      version anterior: renglones 306.20 + 249.99 = 556.19 contra contrapartida 556.18 -> desbalance 0.01
      version nueva:    renglones 306.20 + 249.99, contrapartida 556.19 -> balancea
*/

SET TERM ^ ;

EXECUTE BLOCK AS
DECLARE VARIABLE V_COD_ASIENTO INTEGER;
DECLARE VARIABLE V_CODIGO INTEGER;
BEGIN
  /* Limpieza de una corrida anterior (mismo criterio que rei-redondeo-limpieza.sql) */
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

  /* Indices del mes a ajustar y del siguiente */
  INSERT INTO DET_INDICES (COD_INDICE, ORDEN, MES, ANIO, INDICE) VALUES (4, 4, 9, 2024, 1.1);
  INSERT INTO DET_INDICES (COD_INDICE, ORDEN, MES, ANIO, INDICE) VALUES (4, 5, 10, 2024, 1.2347);
  INSERT INTO DET_INDICES (COD_INDICE, ORDEN, MES, ANIO, INDICE) VALUES (3, 3, 9, 2024, 2);
  INSERT INTO DET_INDICES (COD_INDICE, ORDEN, MES, ANIO, INDICE) VALUES (3, 4, 10, 2024, 2.3333);

  /* Asiento comun que deja saldo deudor en las dos cuentas indexadas */
  V_COD_ASIENTO = GEN_ID(GEN_ASIENTOS, 1);
  SELECT MAX(A.CODIGO) + 1 FROM ASIENTOS A INTO :V_CODIGO;

  INSERT INTO ASIENTOS (COD_ASIENTO, CODIGO, COD_DATO_EJERCICIO, DESCRIPCION, FECHA, COD_EMPRESA,
                        TIPO_ASIENTO, DE_APERTURA, DE_CIERRE)
  VALUES (:V_COD_ASIENTO, :V_CODIGO, 49, 'PRUEBA REI REDONDEO 6429', '2024-09-15', 23,
          'Diario', 0, 0);

  INSERT INTO DET_ASIENTOS (COD_ASIENTO, COD_CUENTA, ITEM, DEBE, HABER, LEYENDA)
  VALUES (:V_COD_ASIENTO, 1659, 1, 2500.49, 0, 'PRUEBA 6429');
  INSERT INTO DET_ASIENTOS (COD_ASIENTO, COD_CUENTA, ITEM, DEBE, HABER, LEYENDA)
  VALUES (:V_COD_ASIENTO, 1073742143, 2, 1500.07, 0, 'PRUEBA 6429');
  INSERT INTO DET_ASIENTOS (COD_ASIENTO, COD_CUENTA, ITEM, DEBE, HABER, LEYENDA)
  VALUES (:V_COD_ASIENTO, 1660, 3, 0, 4000.56, 'PRUEBA 6429');
END^

SET TERM ; ^
