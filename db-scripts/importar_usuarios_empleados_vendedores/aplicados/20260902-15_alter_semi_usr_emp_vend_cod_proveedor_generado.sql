/* ============================================================
   Tarea 8.2 - SEMI_USR_EMP_VEND: columna COD_PROVEEDOR_GENERADO
   Change: add-importacion-usuarios-empleados-vendedores
   ============================================================
   Nullable, mismo patron que las columnas *_GENERADO ya
   existentes (COD_DOMICILIO_GENERADO, COD_EMPLEADO_GENERADO,
   COD_USUARIO_GENERADO, COD_VENDEDOR_GENERADO). Guarda el
   COD_PROVEEDOR devuelto por PROC_ALTA_PROVEEDOR_VENDEDOR al
   darle de alta el Proveedor asociado al Vendedor recien creado
   (tarea 8.3); queda NULL si esa alta no se pudo resolver.
   ============================================================ */

ALTER TABLE SEMI_USR_EMP_VEND
    ADD COD_PROVEEDOR_GENERADO INTEGER;
