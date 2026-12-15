-- Change: fl-emision-chequera-tipo-monto-dominio | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-02
-- Change: fl-emision-chequera-tipo-monto-dominio | Task: 2.1 | Destino: DESARROLLO
-- Borra PROC_GET_TIPOS_MONTO: devolvia 'Importe'/'Porcentaje' fijos en vez de leer el dominio TIPO_MONTO
-- de DOMINIOS. Las columnas TIPO_MONTO_PUNITORIO / TIPO_MONTO_DESCUENTO de grillaVencimientos
-- (abm/EmisionChequera) pasan a PROC_GET_DOMINIO('TIPO_MONTO') antes de aplicar este script (task 3.1).
-- Sin dependencias en RDB$DEPENDENCIES; solo lo usaban esas dos columnas (DET_PROCESOS_SIST_CONTROLES).
-- Rollback: rollback/01-drop-proc-get-tipos-monto-rollback.sql

DROP PROCEDURE PROC_GET_TIPOS_MONTO;
