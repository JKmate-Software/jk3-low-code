-- Change: dreg-ticket-75786-excepciones-visacion | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Change: dreg-ticket-75786-excepciones-visacion | Ticket JKmate #75786
-- Destino: base promed-test (lo aplica el desarrollador a mano). Idempotencia: no es reejecutable, la columna ya existe despues de correrlo.
-- Inverso: ALTER TABLE VISACIONES DROP ES_EXCEPCION;  (copia en rollback/01-alter-visaciones-es-excepcion-rollback.sql)
--
-- Marca la visacion como excepcion por orden incompleta (1) o no (0). Sin NOT NULL a proposito: evita reescribir
-- una tabla grande y las visaciones viejas quedan en NULL; los SP y las consultas usan COALESCE(ES_EXCEPCION, 0).

ALTER TABLE VISACIONES ADD ES_EXCEPCION SMALLINT DEFAULT 0;
