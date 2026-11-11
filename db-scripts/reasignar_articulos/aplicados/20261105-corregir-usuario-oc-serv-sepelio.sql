-- Change: ap-tarea-6668-oc-sepelio-usuario-operador | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-05
-- Change: ap-tarea-6668-oc-sepelio-usuario-operador | Tarea JKmate #6668
-- Corrige COMPROBANTES_PROVEEDORES.COD_USUARIO de las OC generadas por PROC_GENE_ORDENES_SERV_SEP_JK3
-- (reasignar_articulos), que quedaron con 0 (admin). Toma el usuario del primer registro de
-- CIRCUITO_PROCESO_HISTORIAL del comprobante, que grabo el mismo SP con el usuario que opero.
-- Base destino: Plenitud, a mano por el desarrollador (db-scripts no se aplica en bases de cliente).
--   En DESARROLLO afecta 0 filas (verificado 2026-11-05).
-- Idempotente: se puede reejecutar despues de desplegar el SP corregido.
-- Antes de ejecutar: correr el SELECT de rollback/corregir-usuario-oc-serv-sepelio-rollback.sql
--   y guardar su resultado (UPDATE inverso por COD_COMPROBANTE_PROVEEDOR).
-- Verificacion posterior: el SELECT de control al final debe devolver 0.

UPDATE COMPROBANTES_PROVEEDORES C
SET C.COD_USUARIO = (
    SELECT FIRST 1 H.COD_USUARIO
    FROM CIRCUITO_PROCESO_HISTORIAL H
    WHERE H.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
      AND COALESCE(H.COD_USUARIO, 0) <> 0
    ORDER BY H.COD_HIST_PROC_CIRCUITO
)
WHERE C.OBSERVACIONES STARTING WITH 'ORDEN GENERADA DESDE SERVICIO SEPELIO'
  AND C.COD_USUARIO = 0
  AND EXISTS (
    SELECT 1
    FROM CIRCUITO_PROCESO_HISTORIAL H
    WHERE H.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
      AND COALESCE(H.COD_USUARIO, 0) <> 0
  );

-- Control (no modifica): OC del SP que siguen con admin
-- SELECT COUNT(*) FROM COMPROBANTES_PROVEEDORES C
-- WHERE C.OBSERVACIONES STARTING WITH 'ORDEN GENERADA DESDE SERVICIO SEPELIO' AND C.COD_USUARIO = 0;
