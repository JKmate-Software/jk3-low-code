-- Change: ap-ticket-74758-distribuir-importe-cuotas | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-09
-- Change ap-ticket-74758-distribuir-importe-cuotas (tarea #7144, ticket #74758)
-- Excepcion que lanza PROC_PROCESAR_PAGOS_YF cuando PROC_INSERTA_SALDO_A_FAVOR no registra el saldo a favor
-- del sobrante del cobro (la excepcion deshace el cobro completo).
-- Inverso: DROP EXCEPTION EX_SALDO_FAVOR_COBRO;
CREATE OR ALTER EXCEPTION EX_SALDO_FAVOR_COBRO 'No se pudo registrar el saldo a favor del cobro.';
