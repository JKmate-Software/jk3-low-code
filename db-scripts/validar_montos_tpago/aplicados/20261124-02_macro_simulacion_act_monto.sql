-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.2 | Destino: DESARROLLO
   Script 02: macro TPAGACTSIM (CONFIGURACION_GENERAL).

   - TPAGACTSIM (Logico, 0): con 1 la funcion externa LINKS_TPAGOS, ACCION = "ACTUALIZAR_MONTO",
     NO llama a Bancard y registra el intento como SIMULADO (design.md D7). Se crea en 0.

   TIPO_DATO se copia de una macro existente del mismo tipo ('Logico' lleva tilde en la base,
   igual que en el script 03 del change dencinaodo-links-tpagos-reversa-pagos).
   Idempotente: no inserta si la macro ya existe.

   Inverso:
     DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'TPAGACTSIM';
   ===================================================================================== */

INSERT INTO CONFIGURACION_GENERAL (MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_BOOLEANO, MACRO)
SELECT 'MOD_VENTAS', 'TPAGO ACT. MONTO SIMULADA',
       'Con 1 la actualizacion de montos de suscripciones TPago no llama a Bancard (solo pruebas)',
       (SELECT FIRST 1 C.TIPO_DATO FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'AGRCUOT'),
       0, 'TPAGACTSIM'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'TPAGACTSIM');
