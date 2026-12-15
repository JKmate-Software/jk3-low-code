-- Tarea 7106 | Ticket 75545 | Change: apt-tarea-7106-punitorios-sin-factura-hija | Task: 3.2 (DESARROLLO) y 3.4 (tepic-prod)
-- Base destino:
--   - DESARROLLO (firebird-desarrollo), flujo normal de db-scripts.
--   - tepic-prod (firebird-clientes, base "tepic-prod"): lo aplica el agente con ok puntual del desarrollador
--     (decidido el 2026-12-03 para este change; excepcion a "db-scripts no se aplica en bases de cliente").
-- Destructivo (UPDATE): quita NRO_COMPROBANTE_FACTURA_HIJA / COD_TALONARIO_FACTURA_HIJA de las cuotas de
--   punitorio (MONTO = 0, PUNITORIO > 0, sin DESCUENTO), que PROC_GENERAR_FACTURAS_HIJAS_MOV marcaba con la
--   hija del capital cobrado en el mismo recibo aunque la hija no incluye el punitorio.
-- Alcance medido el 2026-12-03: tepic-prod 4.899 cuotas (todas con FECHA_RENDICION en 2026); DESARROLLO 4.709.
--   Hijas que quedan sin ninguna cuota tras la limpieza (desde 2025): 5, todas ya ANULADO = 1
--   (H-0009-00023038, 57310, 57311, 57312 y H-0009-00041577 del talonario 10704).
-- Antes de aplicar en cada base: recontar con el SELECT de abajo y comparar con el conteo del rollback.
-- Respaldo (uno por base, task 3.1 / 3.3): rollback/02-limpiar-factura-hija-cuotas-punitorio-<base>-rollback.sql,
--   con un UPDATE por cuota (COD_CREDITO, CUOTA, PAGO) que repone el talonario y nro de hija actuales.

-- Conteo de control (no modifica nada):
-- SELECT COUNT(*) FROM CUOTAS CU
-- WHERE CU.MONTO = 0 AND CU.PUNITORIO > 0 AND COALESCE(CU.DESCUENTO, 0) = 0
--   AND CU.NRO_COMPROBANTE_FACTURA_HIJA IS NOT NULL;

UPDATE CUOTAS CU
SET CU.NRO_COMPROBANTE_FACTURA_HIJA = NULL,
    CU.COD_TALONARIO_FACTURA_HIJA = NULL
WHERE CU.MONTO = 0
  AND CU.PUNITORIO > 0
  AND COALESCE(CU.DESCUENTO, 0) = 0
  AND CU.NRO_COMPROBANTE_FACTURA_HIJA IS NOT NULL;
