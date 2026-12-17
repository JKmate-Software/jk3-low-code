-- Change: fl-ticket-72649-estados-deuda-por-dias | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Agrega a ESTADOS_DEUDAS el rango de dias de atraso que vuelve automatico a un estado.
-- Columnas nullable: no cambia nada en filas existentes ni en clientes sin rangos cargados.
-- Inverso: rollback/fl-72649-01-estados-deudas-rango-columnas-rollback.sql

ALTER TABLE ESTADOS_DEUDAS ADD DIAS_VENCIDOS_DESDE INTEGER;

ALTER TABLE ESTADOS_DEUDAS ADD DIAS_VENCIDOS_HASTA INTEGER;

COMMENT ON COLUMN ESTADOS_DEUDAS.DIAS_VENCIDOS_DESDE IS 'Dias de atraso desde (inclusive). Cargado = estado automatico, lo asigna PROC_ACT_EST_DEU_X_DIAS. Vacio = estado manual.';

COMMENT ON COLUMN ESTADOS_DEUDAS.DIAS_VENCIDOS_HASTA IS 'Dias de atraso hasta (inclusive). Vacio con DESDE cargado = sin tope.';
