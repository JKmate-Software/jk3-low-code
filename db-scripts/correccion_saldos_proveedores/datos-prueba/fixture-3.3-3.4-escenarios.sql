-- Datos de prueba, solo DESARROLLO. Change: ap-tarea-7067-correccion-saldos-proveedores | Tasks 3.3 y 3.4
-- Fuerza sobre creditos consistentes de DESARROLLO los escenarios de la spec que la base no tiene.
-- Los movimientos "revertidos" usados (1075051858, 1075048903, 1075048888) son movimientos reales con
-- COD_MOVIMIENTO_REVERTIDO informado, de otros proveedores: solo sirven para que la deteccion los vea
-- como invalidos. Aplicado 2026-12-03 (firebird-desarrollo). Despues de corregir con el formulario, las
-- filas quedan rearmadas: el estado previo de cada una esta abajo y en CORRECCIONES_SALDOS_PROV.

-- A. Escenario 3969 (credito sin pagos con pendiente inflado x100). Credito 36190, MONTO 132.456.
--    Previo: PAGO 1 MONTO_CUOTA 132456, sin pagar.
UPDATE CUOTAS_PROVEEDORES SET MONTO_CUOTA = 13245600
WHERE COD_CREDITO_PROVEEDOR = 36190 AND CUOTA = 1 AND PAGO = 1;

-- B. Escenario 3993 (pago con movimiento revertido y pendiente inflado). Credito 35189, MONTO 7.110.000.
--    Previo: PAGO 1 MONTO_CUOTA 7110000, MONTO_PAGADO 3555000, COD_MOVIMIENTO_FONDO 1075025032;
--            PAGO 2 MONTO_CUOTA 3555000, sin pagar.
UPDATE CUOTAS_PROVEEDORES SET COD_MOVIMIENTO_FONDO = 1075051858
WHERE COD_CREDITO_PROVEEDOR = 35189 AND CUOTA = 1 AND PAGO = 1;
UPDATE CUOTAS_PROVEEDORES SET MONTO_CUOTA = 355500000
WHERE COD_CREDITO_PROVEEDOR = 35189 AND CUOTA = 1 AND PAGO = 2;

-- C. Pago nuevo al final: pago 1 con movimiento revertido y el ultimo pago cancelado.
--    Credito 36102, MONTO 182.640. Previo: PAGO 1 MONTO_CUOTA 182640, MONTO_PAGADO 45660,
--    COD_MOVIMIENTO_FONDO 1075047608; PAGO 2 MONTO_CUOTA 136980 pagado completo (mov 1075047610).
UPDATE CUOTAS_PROVEEDORES SET COD_MOVIMIENTO_FONDO = 1075048903
WHERE COD_CREDITO_PROVEEDOR = 36102 AND CUOTA = 1 AND PAGO = 1;

-- D. Escenario saldo a favor 137 (saldo a favor de pago revertido). Saldo a favor 4974, proveedor
--    1073741850, MONTO = SALDO = 7.000. Previo: COD_MOVIMIENTO_FONDO 1075051638.
UPDATE SALDOS_A_FAVOR_PROV SET COD_MOVIMIENTO_FONDO = 1075048888
WHERE COD_SALDO_FAVOR = 4974;
