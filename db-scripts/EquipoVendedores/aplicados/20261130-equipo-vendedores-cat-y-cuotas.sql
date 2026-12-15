-- Change: rg-tarea-6701-equipo-vendedores-front | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: rg-tarea-6701-equipo-vendedores-front | Tarea JKmate #6701
-- Agrega a EQUIPO_VENDEDORES las columnas del DDL de la tarea que faltan en DESARROLLO.
-- Columnas nuevas y nullable: no requiere respaldo en rollback/.
-- Inverso: ALTER TABLE EQUIPO_VENDEDORES DROP COD_CAT_VENDEDORX_DEF, DROP CANT_CUOTAS_ADELANTADAS;

ALTER TABLE EQUIPO_VENDEDORES
  ADD COD_CAT_VENDEDORX_DEF T_CLAVE_UNICA,
  ADD CANT_CUOTAS_ADELANTADAS INTEGER;
