-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCION
-- Base destino: DESARROLLO (CREAR_JK3_DEV) | Change: openspec/changes/apc-mcp-tickets-acceso-por-perfil
-- Limpieza:
--   DELETE FROM MCP_USUARIOS_CLIENTES WHERE COD_USUARIO IN (11116111, 11164111, 15232);
--   UPDATE USUARIOS SET DE_CREAR = 0 WHERE COD_USUARIO IN (11116111, 11164111);
-- Idempotente: reejecutable.
--
-- Replica en DESARROLLO las filas de MCP_USUARIOS_CLIENTES de crear-prod (2026-12-03), para probar
-- con distintos clientes. Diferencias con produccion:
--   - DEV-PGAONA (11116111) y DEV-GOJEDA (11164111) tienen DE_CREAR = 0 en DESARROLLO (1 en
--     produccion): sin el UPDATE caerian en perfil 2 y no se podria probar el perfil 1.
--   - ALONDRATEPIC (15261) no existe en USUARIOS de DESARROLLO: su fila queda afuera (la FK la
--     rechazaria). MIREYATEPIC (15232) cumple el mismo papel (perfil 2, cliente 502194, ya esta en
--     CLIENTES_USUARIOS de DESARROLLO).
--   - En produccion las filas de 15232 y 15261 no tienen efecto: son perfil 2 (DE_CREAR = 0), que
--     se resuelve por CLIENTES_USUARIOS. Se replican igual para que la tabla sea la misma.

UPDATE USUARIOS SET DE_CREAR = 1 WHERE COD_USUARIO IN (11116111, 11164111);

/* FUTURO S.A. (501777): DEV-PGAONA y DEV-GOJEDA (perfil 1) */
UPDATE OR INSERT INTO MCP_USUARIOS_CLIENTES (COD_USUARIO, COD_CLIENTE) VALUES (11116111, 501777) MATCHING (COD_USUARIO, COD_CLIENTE);
UPDATE OR INSERT INTO MCP_USUARIOS_CLIENTES (COD_USUARIO, COD_CLIENTE) VALUES (11164111, 501777) MATCHING (COD_USUARIO, COD_CLIENTE);

/* Cliente 502194: MIREYATEPIC (perfil 2, fila sin efecto, igual que en produccion) */
UPDATE OR INSERT INTO MCP_USUARIOS_CLIENTES (COD_USUARIO, COD_CLIENTE) VALUES (15232, 502194) MATCHING (COD_USUARIO, COD_CLIENTE);

COMMIT;
