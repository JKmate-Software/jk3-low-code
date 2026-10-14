/* Datos de PRUEBA para la instancia DESARROLLO -- change amo-correcion-monetaria-abrir-imprimir-asiento
   (tarea #6233). NO aplicar en produccion.

   Objetivo: que PROC_INDEXAR_MES tenga cuentas a ajustar para probar el GENERAR exitoso del
   formulario abm/correcion_monetaria (100384993).

   PROC_INDEXAR_MES toma el mes ANTERIOR a la fecha ingresada (ADDMONTH(FECHA, -1)) y busca en
   DET_INDICES el indice de ese mes y el del mes siguiente. Hoy el indice 4 (cuenta 1659, imputa a
   1660) solo tiene 12/2023. La cuenta 1659 tiene un HABER de 100 el 12/07/2024 (asiento 96638,
   empresa 23). Se agregan 07/2024 (1) y 08/2024 (1.1), asi el saldo 01/01/2024-31/07/2024 = -100:
     - Fecha a ingresar en el formulario: cualquier dia de 08/2024 (ej. 15/08/2024).
     - Empresa: la 23 (la del movimiento; el SP no filtra el saldo por empresa).
     - Ejercicio: EJ 2024 (COD_DATO_EJERCICIO 49). Al no ser el primer mes del ejercicio, no exige
       asiento de apertura.
     - Ajuste esperado: -100 * ((1.1 - 1) / 1) = -10 sobre la cuenta 1659, contrapartida en 1660.

   Rollback:
     DELETE FROM DET_INDICES WHERE COD_INDICE = 4 AND ANIO = 2024 AND MES IN (7, 8);
     (y el asiento de ajuste generado al probar, si se quiere volver a probar el mismo mes:
      el SP rechaza un segundo asiento ES_AJUSTE = 1 para 08/2024).
*/

INSERT INTO DET_INDICES (COD_INDICE, ORDEN, MES, ANIO, INDICE) VALUES (4, 2, 7, 2024, 1);
INSERT INTO DET_INDICES (COD_INDICE, ORDEN, MES, ANIO, INDICE) VALUES (4, 3, 8, 2024, 1.1);
