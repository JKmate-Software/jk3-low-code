-- =====================================================================================================
-- Rollback de plenitud-test-dm-ticket-75335.sql (Change dm-ticket-75335-reactivacion-masiva-solicitudes)
-- Destino: plenitud-test. Antes de aplicar el consolidado (verificado el 2026-11-13) no existia ninguno de estos
-- objetos, asi que revertir = borrarlos. No toca PROC_ANULAR_CUOTA_PER ni las columnas de CONFIG_CUOTA_PER_CLIENTES,
-- que ya existian en Plenitud.
--
-- ATENCION: borra el historial de reactivaciones (REACTIVACIONES_*). Si se reactivaron solicitudes con el formulario,
-- este script NO las vuelve a dar de baja: para eso, antes de correrlo, usar los valores *_ANT de
-- REACTIVACIONES_SOL_DETALLES / REACTIVACIONES_SOL_INTEGRANTES y poner ANULADO = 0 en las cuotas de
-- REACTIVACIONES_SOL_CUOTAS (como en las tasks 3.5 y 9.7 del change).
--
-- Orden: primero los SPs (de los que llaman a los llamados), despues la excepcion, las tablas de detalle, el lote,
-- el generador, la semi temporal y por ultimo las macros. Quitar antes los webservices/formulario si se llevaron.
-- =====================================================================================================

DROP PROCEDURE PROC_SET_REACTIVACION_MASIVA;

DROP PROCEDURE PROC_IMP_CSV_SEMI_REACT_MASIVA;

DROP PROCEDURE PROC_GET_SEMI_REACT_MASIVA;

DROP PROCEDURE PRV_VAL_SEMI_REACT_MASIVA;

DROP PROCEDURE PRV_DEL_SEMI_REACT_MASIVA;

DROP EXCEPTION EX_REACT_ANULAR_CUOTA;

DROP TABLE REACTIVACIONES_SOL_CUOTAS;

DROP TABLE REACTIVACIONES_SOL_INTEGRANTES;

DROP TABLE REACTIVACIONES_SOL_DETALLES;

DROP TABLE REACTIVACIONES_SOLICITUDES;

DROP SEQUENCE GEN_REACTIVACIONES_SOLICITUDES;

DROP TABLE SEMI_REACTIVACION_MASIVA;

DELETE FROM CONFIGURACION_GENERAL WHERE MACRO IN ('ESTREACORI', 'ESTREACDES');

COMMIT;
