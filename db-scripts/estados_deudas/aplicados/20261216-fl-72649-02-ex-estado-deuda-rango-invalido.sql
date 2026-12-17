-- Change: fl-ticket-72649-estados-deuda-por-dias | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Excepcion que lanza ESTADOS_DEUDAS_BIU_RANGO con un mensaje especifico por caso.
-- Inverso: DROP EXCEPTION EX_ESTADO_DEUDA_RANGO_INVALIDO; (despues de borrar el trigger)

CREATE OR ALTER EXCEPTION EX_ESTADO_DEUDA_RANGO_INVALIDO 'Rango de días vencidos inválido';
