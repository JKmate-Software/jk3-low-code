-- Change: fl-admin-proyectos-correcciones-base | Task: 3.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-26
-- Change: fl-admin-proyectos-correcciones-base
-- GEN_PROYECTOS estaba en 0 con el proyecto 1 existente: el primer alta con COD_PROYECTO NULL
-- (trigger CRE_PROYECTOS) chocaba con la PK. Se lleva al MAX(COD_PROYECTO) verificado en
-- PLENITEST (= 1). Valor propio de esta base: no subir como migracion general.
-- Inverso: SET GENERATOR GEN_PROYECTOS TO 0;

SET GENERATOR GEN_PROYECTOS TO 1;
