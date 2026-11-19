-- Change: ap-tarea-6768-nc-descuento-prorrateo-conceptos | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-12
-- Change: ap-tarea-6768-nc-descuento-prorrateo-conceptos (Tarea JKmate #6768) | Task 1.1
-- Agrega SEMI_FILTRO_ART_DET_COMP.TABLA, igual que en tepic-prod (VARCHAR(32), ISO8859_1, nullable).
-- La usan PROC_PROCESAR_PAGOS_YF_DET_COMP (version tepic) y PROC_INSERT_DETCOMP_DESC_XDETFI para
-- distinguir si la fila del filtro apunta a DET_COMPROBANTES, DET_COMPROBANTES_GASTOS, etc.
-- Las otras columnas que tiene tepic-prod en esta tabla (CANTIDAD_FRACCIONADA, COD_UNIDAD_FRACCION,
-- FECHA_VENCIMIENTO) no las usa este circuito: quedan fuera de alcance.
-- Inverso: rollback/01-SEMI_FILTRO_ART_DET_COMP-TABLA-rollback.sql

ALTER TABLE SEMI_FILTRO_ART_DET_COMP ADD TABLA VARCHAR(32) CHARACTER SET ISO8859_1;
