-- Change: apt-ticket-75494-cambio-proveedor-no-identificado | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
-- Change: apt-ticket-75494-cambio-proveedor-no-identificado | Objeto nuevo
-- Inverso: DROP EXCEPTION EX_SALDO_PROV_NO_DISPONIBLE;
CREATE OR ALTER EXCEPTION EX_SALDO_PROV_NO_DISPONIBLE 'El saldo a favor del proveedor ya no está disponible para reclasificar';
