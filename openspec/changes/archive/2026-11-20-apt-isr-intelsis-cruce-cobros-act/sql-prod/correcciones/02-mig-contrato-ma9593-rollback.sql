/*
  Change: apt-isr-intelsis-cruce-cobros-act | Rollback de correcciones/02-mig-contrato-ma9593.sql
  Base: tepic-prod. Estado previo extraido con SELECT el 2026-11-20:
    SELECT MC.ID, MC.MOVID, MC.CONTRATO FROM MIG_CONTRATO MC WHERE MC.MOVID = 'MA9593'
    -> ID 117047, MOVID 'MA9593', CONTRATO NULL (unico registro con ese MOVID).
  Inverso: vuelve CONTRATO a NULL. Filas esperadas: 1.
  Despues del rollback, volver a correr 04-resolver-puente-mig.sql para que el puente lo refleje.
*/

UPDATE MIG_CONTRATO MC
SET MC.CONTRATO = NULL
WHERE MC.ID = 117047
  AND MC.MOVID = 'MA9593'
  AND MC.CONTRATO = 'Servicios Funerarios MA9593';
