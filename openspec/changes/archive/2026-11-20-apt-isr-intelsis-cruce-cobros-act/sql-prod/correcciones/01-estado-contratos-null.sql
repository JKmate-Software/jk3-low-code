/*
  Change: apt-isr-intelsis-cruce-cobros-act | Correccion de datos 01 (grupo C del documento de diferencias)
  Base: tepic-prod. Requiere ok propio del desarrollador. Rollback: 01-estado-contratos-null-rollback.sql
  Causa: 24 contratos con COD_ESTADO_CONTRATO NULL quedan fuera de PROC_COBROS_ACT por su
  INNER JOIN ESTADOS_CONTRATOS. En MIG_CONTRATO figuran VIGENTE. Decision del desarrollador
  (2026-11-20): asignar VIGENTE (2014) a los 24 (21 estan en el Excel; 95853, 101520 y 129178 no).
  CONTRATOS no tiene triggers de UPDATE. Filas esperadas: 24.
*/

UPDATE CONTRATOS C
SET C.COD_ESTADO_CONTRATO = 2014
WHERE C.COD_CONTRATO IN (114266, 117418, 117865, 119038, 119091, 120347, 120608, 120814, 120955,
                         121690, 122037, 122963, 123040, 123347, 123563, 124276, 125201, 125333,
                         125502, 131567, 132407, 135274, 141622, 141808)
  AND C.COD_ESTADO_CONTRATO IS NULL;
