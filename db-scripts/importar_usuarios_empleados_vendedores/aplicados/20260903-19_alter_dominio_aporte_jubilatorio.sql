/* ============================================================
   Fix bloqueante detectado al probar 9.3/9.6 - dominio
   T_APORTE_JUBILATORIO no acepta 'Estatal'
   Change: add-importacion-usuarios-empleados-vendedores
   ============================================================
   Al correr el script aplicado 20260903-17 (tarea 9.1), el
   desarrollador cambio manualmente el valor por defecto de
   EMPLEADOS.APORTE_JUBILATORIO en PROC_INS_USR_EMP_VEND de
   'Reparto' a 'Estatal'. El dominio T_APORTE_JUBILATORIO tiene
   CHECK (VALUE IS NULL OR (VALUE IN ('Capitalización','Reparto')))
   -- 'Estatal' no es un valor valido, por lo que PROC_INS_USR_EMP_VEND
   fallaba con "validation error for column EMPLEADOS.APORTE_JUBILATORIO"
   para TODAS las filas del lote (rollback completo, sin transaccion
   autonoma por fila -- ver design.md Risks).

   Confirmado con el desarrollador (2026-09-03): extender el dominio
   para agregar 'Estatal' como tercer valor valido, en vez de volver
   a 'Reparto'/'Capitalización'.
   ============================================================ */

ALTER DOMAIN T_APORTE_JUBILATORIO
    DROP CONSTRAINT;

ALTER DOMAIN T_APORTE_JUBILATORIO
    ADD CHECK (VALUE IS NULL OR (VALUE IN ('Capitalización', 'Reparto', 'Estatal')));
