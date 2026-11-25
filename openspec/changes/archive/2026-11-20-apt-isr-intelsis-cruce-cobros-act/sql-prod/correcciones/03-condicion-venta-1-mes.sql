/*
  Change: apt-isr-intelsis-cruce-cobros-act | Correccion de datos 03 (grupo 2 del documento para contabilidad)
  Base: tepic-prod. Requiere ok propio del desarrollador. Rollback: 03-condicion-venta-1-mes-rollback.sql
  Causa: propuestas 93985 (PVA900, contratos 115042/115043) y 99745 (PVA1275, contratos 120818/120819)
  se migraron con condicion de venta 1 (MIGRACION, 0 meses) y el SP las trata como contado.
  Decision de contabilidad (2026-11-20): no son contado, se debieron migrar a 1 mes.
  Se pasa la condicion de venta a 166 ("1 Mes", CANT_PERIODOS_EN_MESES 1), la que ya usan 544
  contratos migrados. El SP la toma de CREDITOS (y de CONTRATOS si el credito no tiene): se cambian ambos.
  Filas esperadas: 4 en CONTRATOS y 4 en CREDITOS.
*/

UPDATE CONTRATOS C
SET C.COD_CONDICION_VENTA = 166
WHERE C.COD_CONTRATO IN (115042, 115043, 120818, 120819)
  AND C.COD_CONDICION_VENTA = 1;

UPDATE CREDITOS CR
SET CR.COD_CONDICION_VENTA = 166
WHERE CR.COD_CREDITO IN (115042, 115043, 120818, 120819)
  AND CR.COD_CONDICION_VENTA = 1;
