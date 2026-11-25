/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 4.1 | Destino: SOLO DESARROLLO
   Datos de prueba: prende el modo simulacion de la actualizacion de montos TPago para la
   prueba de punta a punta (design.md D7). No se aplica en produccion.

   Consulta 0 (antes, solo lectura): estado de la macro y contratos candidatos.
     SELECT MACRO, VALOR_BOOLEANO FROM CONFIGURACION_GENERAL WHERE MACRO = 'TPAGACTSIM';
     SELECT FIRST 5 * FROM PROC_LIST_DIF_MONTOS_TPAGO(365) WHERE PERMITE_ACTUALIZAR = 1;

   Inverso (al terminar la prueba, task 4.4):
     UPDATE CONFIGURACION_GENERAL SET VALOR_BOOLEANO = 0 WHERE MACRO = 'TPAGACTSIM';
   ===================================================================================== */

UPDATE CONFIGURACION_GENERAL SET VALOR_BOOLEANO = 1 WHERE MACRO = 'TPAGACTSIM';
