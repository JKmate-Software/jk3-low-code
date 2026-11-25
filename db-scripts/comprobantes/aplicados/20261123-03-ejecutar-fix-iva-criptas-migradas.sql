-- Change: apt-tarea-5963-fix-iva-criptas-migradas | Task: 2.2 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-23 | FECHA_HORA_RESPALDO: 2026-11-23 19:55:47.4410
-- Change: apt-tarea-5963-fix-iva-criptas-migradas | Tarea JKmate #5963
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Correccion de datos propia de tepic-prod: no se replica en DESARROLLO ni se sube al repositorio de
--   migraciones (01 y 02 tampoco: son temporales, design.md D9).
-- Alcance: solo facturas con saldo (design.md D8): credito sin baja, no anulado, estado de deuda con
--   ACTIVA = 1 y al menos una cuota no anulada sin rendir. Relevamiento 2026-11-23: 11 facturas,
--   11 renglones, 8 descuentos, IVA de renglones 44.862,887.
-- Destructivo (UPDATE sobre COMPROBANTES, DET_COMPROBANTES y DET_COMPROBANTES_DESCUENTOS): el SP respalda
--   cada fila en RESPALDOS_FIX_IVA_CRIPTAS antes de modificarla.
-- Precondicion: la simulacion PROC_FIX_IVA_CRIPTAS_MIGRADAS('2025-12-31', 1) coincide con lo relevado
--   (tasks.md 2.1) y se corre fuera de horario (design.md, Risks).
-- Inverso: rollback/fix-iva-criptas-migradas-rollback.sql con el FECHA_HORA_RESPALDO de esta ejecucion.

SELECT * FROM PROC_FIX_IVA_CRIPTAS_MIGRADAS('2025-12-31', 0);
