/* Nombre: ALTER DOMAIN T_TIPO_CUENTA_BANCO
   Descripción: Amplía el dominio compartido T_TIPO_CUENTA_BANCO (usado por CUENTAS_FONDOS,
     PROVEEDORES, SEMI_PROVEEDORES, MEDIOS_COBROS_BANCOS y varias vistas) de VARCHAR(16) a
     VARCHAR(20), y agrega al CHECK los valores 'Cuenta Vista' y 'Chequera Electrónica'.
     Cambio puramente aditivo/expansivo: no reduce longitud ni quita valores existentes.
   Última modificación: 2026-09-04 - change importar-usuarios-cod-tipo-cuenta */

ALTER DOMAIN T_TIPO_CUENTA_BANCO TYPE VARCHAR(20);

ALTER DOMAIN T_TIPO_CUENTA_BANCO DROP CONSTRAINT;

ALTER DOMAIN T_TIPO_CUENTA_BANCO ADD CHECK (VALUE IS NULL OR (VALUE IN (
    'Cuenta Corriente', 'Caja de Ahorro', 'Tarjeta de Debito', 'Cuenta de Cheques', 'Cuenta clave',
    'Cuenta Vista', 'Chequera Electrónica'
)));
