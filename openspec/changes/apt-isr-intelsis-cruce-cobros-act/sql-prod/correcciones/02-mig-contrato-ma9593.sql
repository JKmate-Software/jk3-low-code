/*
  Change: apt-isr-intelsis-cruce-cobros-act | Correccion de datos 02 (grupo E / B2 del documento de diferencias)
  Base: tepic-prod. Requiere ok propio del desarrollador. Rollback: 02-mig-contrato-ma9593-rollback.sql
  Causa: MIG_CONTRATO ID 117047 (MOVID MA9593, propuesta 117047) tiene CONTRATO NULL y el puente del
  cruce no lo resuelve: el mismo contrato figura como SOLO_EXCEL (MA9593) y SOLO_PROD (117047).
  Decision del desarrollador (2026-11-20): completar CONTRATO con el valor del Excel (fila 15.950).
  Filas esperadas: 1. Despues, volver a correr 04-resolver-puente-mig.sql (idempotente).
*/

UPDATE MIG_CONTRATO MC
SET MC.CONTRATO = 'Servicios Funerarios MA9593'
WHERE MC.ID = 117047
  AND MC.MOVID = 'MA9593'
  AND MC.CONTRATO IS NULL;
