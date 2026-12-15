-- Change: ap-ticket-74402-importacion-mov-fondos-nro-y-reporte | Task: 1.1 | Base: desarrollo | Modo: firebird | Aplicado: 2026-10-21
-- Change: ap-ticket-74402-importacion-mov-fondos-nro-y-reporte | Task: 1.1
-- Base destino: DESARROLLO.
-- Agrega a SEMI_IMPORTA_MOV_FONDO_CC las columnas de tercero resuelto que usan
-- PROC_VALIDA_IMPORTA_MOV_FONDO (UPDATE) y PROC_UPD_IMPORTA_MOV_FONDO_CC (SELECT).
-- Definicion tomada de Plenitud (PLENITUD20260815.fdb): dominio T_CLAVE_UNICA, nullable.
--
-- NO idempotente: falla si las columnas ya existen. Antes de ejecutar, verificar con:
--   SELECT RDB$FIELD_NAME FROM RDB$RELATION_FIELDS
--   WHERE RDB$RELATION_NAME = 'SEMI_IMPORTA_MOV_FONDO_CC'
--   AND RDB$FIELD_NAME IN ('COD_PROVEEDOR', 'COD_CLIENTE', 'COD_EMPLEADO');
--
-- Inverso (rollback), ejecutar DESPUES de revertir 04 y 05:
--   ALTER TABLE SEMI_IMPORTA_MOV_FONDO_CC DROP COD_PROVEEDOR;
--   ALTER TABLE SEMI_IMPORTA_MOV_FONDO_CC DROP COD_CLIENTE;
--   ALTER TABLE SEMI_IMPORTA_MOV_FONDO_CC DROP COD_EMPLEADO;
--
-- No aplicar en Plenitud (ya existen).

ALTER TABLE SEMI_IMPORTA_MOV_FONDO_CC ADD COD_PROVEEDOR T_CLAVE_UNICA;

ALTER TABLE SEMI_IMPORTA_MOV_FONDO_CC ADD COD_CLIENTE T_CLAVE_UNICA;

ALTER TABLE SEMI_IMPORTA_MOV_FONDO_CC ADD COD_EMPLEADO T_CLAVE_UNICA;
