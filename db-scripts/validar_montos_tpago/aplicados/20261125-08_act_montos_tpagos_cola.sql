-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.7 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.7 | Destino: DESARROLLO
   Script 08: ACT_MONTOS_TPAGOS pasa a ser tambien la COLA de actualizaciones (design.md D9).
   (MODIFICA una tabla existente del change, vacia al 2026-11-25.)

   - COD_LOTE: agrupa los items que el usuario confirmo juntos (GEN_LOTES_ACT_MONTO_TPAGO).
   - FECHA_HORA_PROCESO: cuando se tomo / termino el item (para detectar EN_PROCESO colgados).
   - ESTADO admite ademas PENDIENTE, EN_PROCESO y NO_VALIDO.
   - Indices por ESTADO y COD_LOTE (busqueda de pendientes).

   Estado previo: rollback/08_act_montos_tpagos_cola-rollback.sql
   ===================================================================================== */

ALTER TABLE ACT_MONTOS_TPAGOS ADD COD_LOTE INTEGER;

ALTER TABLE ACT_MONTOS_TPAGOS ADD FECHA_HORA_PROCESO TIMESTAMP;

ALTER TABLE ACT_MONTOS_TPAGOS DROP CONSTRAINT CHK_ACT_MONTOS_TPAGOS_ESTADO;

ALTER TABLE ACT_MONTOS_TPAGOS ADD CONSTRAINT CHK_ACT_MONTOS_TPAGOS_ESTADO CHECK (ESTADO IN
    ('PENDIENTE', 'EN_PROCESO', 'ACTUALIZADO', 'SIMULADO', 'NO_VALIDO', 'ERROR_API', 'ERROR_COMUNICACION'));

CREATE SEQUENCE GEN_LOTES_ACT_MONTO_TPAGO;

CREATE INDEX IDX_ACT_MONTOS_TPAGOS_EST ON ACT_MONTOS_TPAGOS (ESTADO);

CREATE INDEX IDX_ACT_MONTOS_TPAGOS_LOTE ON ACT_MONTOS_TPAGOS (COD_LOTE);
