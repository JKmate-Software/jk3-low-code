/* Limpieza de datos de PRUEBA en DESARROLLO -- change amo-correcion-monetaria-abrir-imprimir-asiento.

   Durante el testing se genero un segundo asiento de ajuste, COD_ASIENTO 96650 (CODIGO 124253,
   30/09/2024, "R.E.I. MES: 8/2024", empresa 23), con coeficiente -1 (HABER -110 en 1659 y HABER 110
   en 1660). Ese coeficiente sale de un bug que ya existia en PROC_INDEXAR_MES: si no hay indice del
   mes siguiente, INDICE_MES_PROX queda en 0 (el SELECT ... INTO sin filas no lo pone en NULL) y el
   ajuste da -100% del saldo. El asiento no tiene valor contable; se borra. El asiento valido de la
   prueba (96649, R.E.I. MES: 7/2024) se conserva.
*/

DELETE FROM DET_ASIENTOS WHERE COD_ASIENTO = 96650;
DELETE FROM ASIENTOS WHERE COD_ASIENTO = 96650;
