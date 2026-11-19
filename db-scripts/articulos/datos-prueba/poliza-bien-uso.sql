-- DATOS DE PRUEBA — NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/rg-articulos-bienes-uso-comprobantes-compra (task 5.2)
-- Limpieza: correr el UPDATE comentado al final (E.S001 tenia POLIZA, TIPO_POLIZA y FACTURA en NULL
--           el 2026-10-28). Idempotente: reejecutable.
-- Carga datos que abm/articulos no maneja, para verificar que guardar el bien desde el formulario
-- ya no los pone en NULL (PROC_GRABAR_BIENES_DE_USO_WEB con COALESCE).

UPDATE BIENES_USO
SET POLIZA = 'POL-PRUEBA-6396',
    TIPO_POLIZA = 'TODO RIESGO',
    FACTURA = 'FC-PRUEBA-6396'
WHERE COD_BIEN_USO = 'E.S001';

-- Limpieza:
-- UPDATE BIENES_USO SET POLIZA = NULL, TIPO_POLIZA = NULL, FACTURA = NULL WHERE COD_BIEN_USO = 'E.S001';
