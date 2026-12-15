/* Nombre: ALTER TABLE EMPLEADOS ADD TIPO_CUENTA
   Descripción: Agrega el campo TIPO_CUENTA (opcional) a EMPLEADOS, tipado con el dominio
     T_TIPO_CUENTA_BANCO, para registrar el tipo de cuenta bancaria del empleado importado.
     Sin FK: el dominio ya valida los valores permitidos vía su CHECK.
   Última modificación: 2026-09-04 - change importar-usuarios-cod-tipo-cuenta */

ALTER TABLE EMPLEADOS ADD TIPO_CUENTA T_TIPO_CUENTA_BANCO;
