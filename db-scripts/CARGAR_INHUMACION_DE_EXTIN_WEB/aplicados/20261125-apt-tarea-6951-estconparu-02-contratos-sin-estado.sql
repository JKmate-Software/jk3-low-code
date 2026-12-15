-- Change: apt-tarea-6951-estconparu-estado-contrato | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/*
  Corrige los contratos con COD_ESTADO_CONTRATO NULL (los dejo CARGAR_INHUMACION_DE_EXTIN_WEB sin la
  macro ESTCONPARU), segun su estado de otorgamiento, y pasa a 2001 los 3 contratos inhumados que se
  restauraron a 2014 VIGENTE en tepic-prod. 3 sentencias. Aplicar despues de 01 (macro).
  Alcance al 2026-11-25:
    tepic-prod: 189 (otorg. 4 -> 2001), 2 (otorg. 3 -> 2000), 3 (2014 -> 2001)
    DESARROLLO: 207 (otorg. 4 -> 2001), 2 (otorg. 3 -> 2000), 0 (ahi tienen otorgamiento 2)
  Destructivo: requiere el rollback de la base extraido antes (task 2.1 / 3.1).
  Bases: DESARROLLO (jkmate-apply) y tepic-prod (excepcion trabajo-en-tepic-prod, ok aparte).
*/

UPDATE CONTRATOS C SET C.COD_ESTADO_CONTRATO = 2001
WHERE C.COD_ESTADO_CONTRATO IS NULL AND C.COD_ESTADO_OTORGAMIENTO = 4;

UPDATE CONTRATOS C SET C.COD_ESTADO_CONTRATO = 2000
WHERE C.COD_ESTADO_CONTRATO IS NULL AND C.COD_ESTADO_OTORGAMIENTO = 3;

UPDATE CONTRATOS C SET C.COD_ESTADO_CONTRATO = 2001
WHERE C.COD_CONTRATO IN (114561, 117095, 133725)
  AND C.COD_ESTADO_CONTRATO = 2014 AND C.COD_ESTADO_OTORGAMIENTO = 4;
