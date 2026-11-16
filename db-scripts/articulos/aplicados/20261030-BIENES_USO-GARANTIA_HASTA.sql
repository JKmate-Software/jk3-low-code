-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-30
-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.2 | Tarea D-6396 / Ticket #74905
-- DDL sobre tabla existente: agrega una columna nullable, no toca datos.
-- Inverso: ALTER TABLE BIENES_USO DROP GARANTIA_HASTA;  (antes, volver PROC_GET_BIEN_USO y
--          PROC_GRABAR_BIENES_DE_USO_WEB a su rollback)

ALTER TABLE BIENES_USO ADD GARANTIA_HASTA DATE;

COMMENT ON COLUMN BIENES_USO.GARANTIA_HASTA IS 'Fecha hasta la que rige la garantia de la compra del bien (factura en COD_COMPROBANTE_PROVEEDOR)';
