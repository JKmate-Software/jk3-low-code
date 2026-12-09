-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      EX_DEV_SALDOS_FAVOR (excepcion NUEVA)
  Uso:         la lanzan PRV_GET_PLAN_DEV_SALDOS_FAV y PROC_UPD_SEMI_DEV_SALDOS_FAV ante una falla
               una vez empezada la grabacion del lote, para que Firebird deshaga todo (design D6).
               El mensaje real se pasa en cada EXCEPTION.
  Inverso:     DROP EXCEPTION EX_DEV_SALDOS_FAVOR;
               (despues de borrar los SPs que la usan)
  Base ISO8859_1: sin literales acentuados.
*/
CREATE OR ALTER EXCEPTION EX_DEV_SALDOS_FAVOR 'Error al generar las devoluciones de saldos a favor';
