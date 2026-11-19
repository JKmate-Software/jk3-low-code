-- Change: apt-tipos-comprobantes-es-construccion-diot | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-17
-- Change: apt-tipos-comprobantes-es-construccion-diot | Tarea 6834 | Ticket 73822
-- Base destino: DESARROLLO (firebird-desarrollo). No se aplica en bases de cliente.
-- Que hace: agrega a TIPOS_COMPROBANTES la marca ES_CONSTRUCCION_DIOT (dominio T_BOOLEAN_NULL: SMALLINT
--   nullable, 0/1). NULL/0 = tratamiento normal en la DIOT; 1 = tipo de comprobante de construccion
--   (neto a columna 16 e IVA a columna 38, ver change apt-tarea-6831-diot-comprobante-construccion).
-- No destructivo (columna nueva, nullable, sin default). No idempotente: verificar antes que la columna no
--   exista en RDB$RELATION_FIELDS.
-- Inverso: ALTER TABLE TIPOS_COMPROBANTES DROP ES_CONSTRUCCION_DIOT;
--   (antes, eliminar el control CHK_ES_CONSTRUCCION_DIOT del formulario tipos_de_comprobantes)

ALTER TABLE TIPOS_COMPROBANTES ADD ES_CONSTRUCCION_DIOT T_BOOLEAN_NULL;
