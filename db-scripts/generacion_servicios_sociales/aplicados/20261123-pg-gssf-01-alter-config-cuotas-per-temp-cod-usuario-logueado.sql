-- Change: pg-gen-serv-soc-futuro-ajustes | Task: 1.2 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-23
-- Change OpenSpec: pg-gen-serv-soc-futuro-ajustes (tarea JKmate #6878) | Task: 1.2
-- Sincroniza DESARROLLO con futuro-prod: columna usada por PROC_SET_US_LOG_CONFCUOPER_TEMP
-- (script 02). En futuro-prod ya existe: INTEGER, nullable, sin FK.
-- Objeto nuevo (columna). Inverso:
--   ALTER TABLE CONFIG_CUOTAS_PER_TEMP DROP COD_USUARIO_LOGUEADO;

ALTER TABLE CONFIG_CUOTAS_PER_TEMP ADD COD_USUARIO_LOGUEADO INTEGER;
