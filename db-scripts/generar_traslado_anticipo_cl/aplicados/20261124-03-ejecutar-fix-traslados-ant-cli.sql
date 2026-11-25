-- Change: apt-tarea-6933-traslados-anticipos-duplicados | Task: 2.1-2.5 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-24
-- Change: apt-tarea-6933-traslados-anticipos-duplicados | Tarea JKmate #6933
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador
--   para cada paso. Requiere 01 y 02. Los movimientos del exceso se crean con el COD_USUARIO del
--   traslado original; el segundo parametro (NULL) solo seria el respaldo si el original no tuviera.
-- Reversion de los datos: rollback/fix-traslados-ant-cli-revertir.sql.

-- Paso 1: simulacion (no modifica fondos ni cuotas; llena FIX_TRASL_ANT_CLI_CASOS)
SELECT * FROM PROC_FIX_TRASLADOS_ANT_CLI(1, NULL);

-- Paso 2: revision con el desarrollador (detalle por cobro)
SELECT K.NRO_ORIGEN, K.TOTAL_ORIGEN, K.NRO_TRASLADO, K.ORIGEN_TRASLADO, K.FECHA, K.FECHA_HORA_CARGA,
  K.TOTAL, K.CLASE, K.IMPORTE_CORRECTO, K.IMPORTE_AJUSTE, K.ESTADO, K.OBSERVACION
FROM FIX_TRASL_ANT_CLI_CASOS K
ORDER BY K.ESTADO, K.COD_MOVIMIENTO_ORIGEN, K.FECHA_HORA_CARGA;

-- Paso 3: aplicacion (solo con ok explicito sobre el resultado del paso 2)
SELECT * FROM PROC_FIX_TRASLADOS_ANT_CLI(0, NULL);
-- COMMIT;

-- Paso 4: verificacion. Debe devolver 0 filas en estado PENDIENTE y la segunda simulacion, 0 casos nuevos
SELECT K.ESTADO, K.CLASE, COUNT(*), SUM(K.IMPORTE_AJUSTE) FROM FIX_TRASL_ANT_CLI_CASOS K GROUP BY 1, 2;
SELECT * FROM PROC_FIX_TRASLADOS_ANT_CLI(1, NULL);

-- Paso 5: listado para contabilidad
-- 5a. Resumen para el asiento de ajuste mensual: por mes del traslado y par de cuentas.
--     El ajuste revierte el traslado de mas: DEBE la cuenta del renglon HABER y HABER la del renglon DEBE.
SELECT EXTRACT(YEAR FROM K.FECHA) * 100 + EXTRACT(MONTH FROM K.FECHA) PERIODO,
  K.CUENTA_CONTABLE_DEBE, K.CUENTA_CONTABLE_HABER,
  COUNT(*) TRASLADOS, SUM(K.IMPORTE_AJUSTE) IMPORTE_AJUSTE
FROM FIX_TRASL_ANT_CLI_CASOS K
WHERE K.IMPORTE_AJUSTE <> 0 AND K.ESTADO = 'APLICADO'
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;

-- 5b. Detalle por traslado (respaldo del asiento)
SELECT EXTRACT(YEAR FROM K.FECHA) * 100 + EXTRACT(MONTH FROM K.FECHA) PERIODO,
  K.NRO_ORIGEN, K.TOTAL_ORIGEN, K.COD_CLIENTE, K.NRO_TRASLADO, K.ORIGEN_TRASLADO, K.FECHA,
  K.COD_ASIENTO_CONTABLE, K.TOTAL, K.CLASE, K.IMPORTE_CORRECTO, K.IMPORTE_AJUSTE,
  K.CUENTA_CONTABLE_DEBE, K.CUENTA_CONTABLE_HABER,
  (SELECT TRIM(M.NRO_COMPROBANTE) FROM MOVIMIENTOS_FONDOS M WHERE M.COD_MOVIMIENTO_FONDO = K.COD_MOVIMIENTO_EXCESO) NRO_MOVIMIENTO_EXCESO
FROM FIX_TRASL_ANT_CLI_CASOS K
WHERE K.IMPORTE_AJUSTE <> 0 AND K.ESTADO = 'APLICADO'
ORDER BY 1, K.NRO_ORIGEN, K.FECHA_HORA_CARGA;

-- 5c. Casos que quedaron para revision manual
SELECT K.NRO_ORIGEN, K.NRO_TRASLADO, K.TOTAL, K.CLASE, K.IMPORTE_AJUSTE, K.OBSERVACION
FROM FIX_TRASL_ANT_CLI_CASOS K
WHERE K.ESTADO = 'MANUAL'
ORDER BY K.COD_MOVIMIENTO_ORIGEN, K.FECHA_HORA_CARGA;
