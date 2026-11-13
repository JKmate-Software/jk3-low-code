-- Change: ap-diot-iva-comisiones-bancarias | Task: 2.0 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Change: ap-diot-iva-comisiones-bancarias | Tarea 6690 | Ticket 73822
-- Base destino: DESARROLLO (design.md D1). En tepic ya existe: NO correr alla.
-- Agrega ENTIDADES.COD_PROVEEDOR (proveedor asociado al banco), igual que en tepic
-- (E:\Bases\JARDINESTEPIC20261013.fdb, extraido 2026-11-13): dominio T_CLAVE_UNICA, nulos permitidos,
-- FK_ENTIDADES_PROV -> PROVEEDORES(COD_PROVEEDOR) ON UPDATE CASCADE (delete RESTRICT, el default).
-- Lo usa el bloque de comisiones bancarias de PROC_EXPORTAR_DIOT_BORRADOR (01-...).
-- Orden: aplicar ANTES de 01-proc_exportar_diot_borrador_comisiones.sql.
--
-- Inverso (objetos nuevos, sin respaldo aparte; antes, revertir 02 y 01 con sus rollback):
--   ALTER TABLE ENTIDADES DROP CONSTRAINT FK_ENTIDADES_PROV;
--   ALTER TABLE ENTIDADES DROP COD_PROVEEDOR;

ALTER TABLE ENTIDADES ADD COD_PROVEEDOR T_CLAVE_UNICA;

ALTER TABLE ENTIDADES ADD CONSTRAINT FK_ENTIDADES_PROV FOREIGN KEY (COD_PROVEEDOR) REFERENCES PROVEEDORES (COD_PROVEEDOR) ON UPDATE CASCADE;
