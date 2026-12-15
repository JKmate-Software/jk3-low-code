-- Ensancha PROVEEDORES.RAZON_SOCIAL de VARCHAR(50) a VARCHAR(100) en DESARROLLO, para igualarla con Plenitud.
-- Pedido posterior al change amo-generador-asientos-compras-proveedor-imprimir (tarea JKmate #6249).
--
-- Firebird no permite cambiar el tipo de una columna que forma parte de una restriccion
-- ("Cannot update index segment used by an Integrity Constraint"), por eso se quita UK_PROVEEDORES2,
-- se altera la columna y se recrea la restriccion igual (UNIQUE sobre RAZON_SOCIAL, ascendente).
-- UK_PROVEEDORES2 no es referenciada por ninguna FK (verificado en RDB$REF_CONSTRAINTS).
-- La vista VW_PROVEEDORES_ADD comparte el dominio de la columna y se ensancha con ella.
-- 328 procedimientos dependen de la columna: no fallan con los datos actuales (<= 50), pero los que guarden el valor
-- en variables VARCHAR(50) pueden fallar con razones sociales de mas de 50 caracteres.
--
-- Despues de este script, correr tambien PROC_TRAER_ASIENTOS_COMPRAS-razon-social-100.sql.
--
-- PENDIENTE DE CONFIRMACION -- no ejecutar sin validacion explicita del desarrollador.

ALTER TABLE PROVEEDORES DROP CONSTRAINT UK_PROVEEDORES2;

ALTER TABLE PROVEEDORES ALTER COLUMN RAZON_SOCIAL TYPE VARCHAR(100);

ALTER TABLE PROVEEDORES ADD CONSTRAINT UK_PROVEEDORES2 UNIQUE (RAZON_SOCIAL);
