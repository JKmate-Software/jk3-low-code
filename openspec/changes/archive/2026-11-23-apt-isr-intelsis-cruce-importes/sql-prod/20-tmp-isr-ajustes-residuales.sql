/*
  Change: apt-isr-intelsis-cruce-importes (task 4.2/4.6 - ajustes residuales de la corrida 14)
  Base destino: tepic-prod. NO es un script de db-scripts/. Requiere ok explicito del desarrollador.
  1 sentencia, corta. Solo escribe en TMP_ISR_AJUSTES (18-tmp-isr-ajustes.sql).
  Decision del desarrollador (2026-11-21): los 12 contratos que quedan con diferencia de importes sin
  causa general se ajustan para respetar el Excel de Intelisis en el ejercicio 2025:
    - Abonos puntuales: BR3073, BR3447, CEN6475, MA5990, MA6826, MA7906, MA8794, MA9775, MA10810,
      PVA2249, PVA2251.
    - Devolucion: PVA1896.
  Se cargan todos sus renglones de nivel R de la corrida 14 (una fila por contrato y columna con
  diferencia de $1 o mas): 30 filas. IMPORTE = DIFERENCIA (JK - Excel).
  Quedan aceptados sin ajuste (decision del desarrollador): las 15 filas repetidas del Excel, las 2
  filas de $1 (BR4273, BR4737), los 7 contratos de la situacion C y los 11 pares PVA con el importe
  cruzado entre sus contratos (nivel C en 0).
  Requiere TMP_PROC_COBROS_ACT v10 (21-...) para que se apliquen los conceptos nuevos (abonos, IVA,
  precio, bonificaciones).
  Inverso: DELETE FROM TMP_ISR_AJUSTES WHERE OBSERVACIONES STARTING WITH 'Corrida 14:';
*/

INSERT INTO TMP_ISR_AJUSTES (COD_CONTRATO, EJERCICIO, CONCEPTO, IMPORTE, OBSERVACIONES)
SELECT H.COD_CONTRATO, 2025, TRIM(H.COLUMNA), H.DIFERENCIA,
  'Corrida 14: diferencia residual, se respeta el Excel de Intelisis (decision del desarrollador)'
FROM TMP_CRUCE_IMP_HIST H
WHERE H.NRO_CORRIDA = 14 AND H.NIVEL = 'R' AND H.COD_CONTRATO IS NOT NULL AND H.COLUMNA <> 'SIN_PAR'
  AND H.CONTRATO_EXCEL IN ('SERVICIOS FUNERARIOS BR3073', 'SERVICIOS FUNERARIOS BR3447',
    'SERVICIOS FUNERARIOS CEN6475', 'SERVICIOS FUNERARIOS MA5990', 'SERVICIOS FUNERARIOS MA6826',
    'SERVICIOS FUNERARIOS MA7906', 'SERVICIOS FUNERARIOS MA8794', 'SERVICIOS FUNERARIOS MA9775',
    'SERVICIOS FUNERARIOS MA10810', 'SERVICIOS FUNERARIOS PVA2249', 'SERVICIOS FUNERARIOS PVA2251',
    'SERVICIOS FUNERARIOS PVA1896');
