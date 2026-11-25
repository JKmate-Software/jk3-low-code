-- Change: apt-ticket-75494-cambio-proveedor-no-identificado | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
-- Change: apt-ticket-75494-cambio-proveedor-no-identificado | INSERT de catálogo (también para producción)
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'PROVNOIDEN';
-- Idempotente: no inserta si la macro ya existe. El valor (VALOR_ENTERO) lo carga cada cliente.
INSERT INTO CONFIGURACION_GENERAL (COD_CONFIGURACION, MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO,
  VALOR_BOOLEANO, TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO, VALOR_ENTERO)
SELECT GEN_ID(GEN_CONFIGURACION_GENERAL, 1), 'MOD_COMPRA', 'Proveedor no identificado',
  'Proveedor al que se cargan los anticipos de proveedores no identificados. Se reclasifican al proveedor real desde el formulario Cambio de proveedor a pago no identificado.',
  'Numérico', 0, 'PROVEEDORES', 'COD_PROVEEDOR', 'RAZON_SOCIAL', 'PROVNOIDEN', NULL
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'PROVNOIDEN');
