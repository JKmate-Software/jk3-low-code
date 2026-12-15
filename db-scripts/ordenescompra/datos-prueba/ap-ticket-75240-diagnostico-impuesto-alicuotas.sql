-- Change: ap-ticket-75240-impuesto-alicuotas-semi | Task: 3.1
-- Diagnostico de SOLO LECTURA (no modifica nada). Correrlo a mano en la base que se quiera revisar
-- (ej. la de Valles Unidos) para ubicar comprobantes de proveedor ya grabados cuya alicuota de
-- impuesto (no IVA, no percepcion, tipo Porcentaje) no coincide con neto de la linea x porcentaje,
-- es decir, los cerrados sin reeditar "Editar alicuotas" antes del ticket 75240.
-- Ajustar la fecha desde. La correccion de esos comprobantes/asientos queda fuera de este change.

SELECT X.*
FROM (
    SELECT C.COD_COMPROBANTE_PROVEEDOR, C.COD_PROVEEDOR, C.NRO_COMPROBANTE, C.FECHA,
           A.ORDEN_DETALLE, A.COD_ALICUOTA, A.DETALLE, D.NETO,
           A.IMPORTE AS IMPUESTO_GRABADO,
           (SELECT FIRST 1 V.PORCENTAJE FROM ALICUOTAS_VALIDAS(C.FECHA) V
             WHERE V.COD_ALICUOTA = A.COD_ALICUOTA) AS PORCENTAJE
    FROM COMPROBANTES_PROVEEDORES C
    INNER JOIN DET_COMPROBANTES_PROV_ALICUOTAS A ON A.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
    INNER JOIN DET_COMPROBANTES_PROVEEDORES D ON D.COD_COMPROBANTE_PROVEEDOR = A.COD_COMPROBANTE_PROVEEDOR
                                             AND D.ORDEN = A.ORDEN_DETALLE
    INNER JOIN ALICUOTAS AL ON AL.COD_ALICUOTA = A.COD_ALICUOTA
    WHERE A.ES_IVA = 0
      AND A.ES_PERCEPCION = 0
      AND AL.TIPO_MONTO = 'Porcentaje'
      AND COALESCE(C.ANULADO, 0) = 0
      AND C.FECHA >= DATE '2026-01-01'
) X
WHERE ABS(X.IMPUESTO_GRABADO - ROUND(X.NETO * X.PORCENTAJE / 100, 2)) > 0.01
ORDER BY X.FECHA DESC;
