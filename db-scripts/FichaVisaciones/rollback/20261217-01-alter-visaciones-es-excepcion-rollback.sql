-- Rollback de 01-alter-visaciones-es-excepcion.sql (change dreg-ticket-75786-excepciones-visacion).
-- Aplicar DESPUES de volver a las versiones previas de los SP (02 y 03 de rollback/), porque esos SP
-- en su version nueva leen/escriben VISACIONES.ES_EXCEPCION y el DROP los dejaria invalidos.
-- Se pierde lo registrado en la columna: las visaciones marcadas como excepcion dejan de estar marcadas.

ALTER TABLE VISACIONES DROP ES_EXCEPCION;
