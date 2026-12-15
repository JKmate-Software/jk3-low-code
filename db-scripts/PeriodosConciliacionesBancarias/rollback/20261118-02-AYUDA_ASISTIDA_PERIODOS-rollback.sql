-- 02 - Respaldo de la ayuda asistida de abm/PeriodosConciliacionesBancarias (11174592) antes de
-- 02-AYUDA_ASISTIDA_PERIODOS.sql. Extraído 2026-11-18 de DESARROLLO (firebird-desarrollo).
-- Versiones vigentes antes del cambio: cabecera COD_AYUDA_ASISTIDA_JK3_COD 722; pasos 10795..10802
-- (COD_MODIFICACION 2), en este orden: 1 Cuenta, 2 Banco, 3 Acumula Saldo Cartola, 4 Extracto Desde,
-- 5 Extracto Hasta, 6 Pendientes Desde, 7 Pendientes Hasta, 8 Saldo Inicial.
-- Para revertir: borrar las versiones nuevas y devolver el orden original de las vigentes.

DELETE FROM DET_AYUDAS_ASISTIDAS_JK3 WHERE COD_AYUDA_ASISTIDA_JK3 = 11174592
  AND COD_DESARROLLADOR_MODIFICA = 1117461 AND COD_MODIFICACION = 3;

DELETE FROM AYUDAS_ASISTIDAS_JK3 WHERE COD_AYUDA_ASISTIDA_JK3 = 11174592 AND COD_AYUDA_ASISTIDA_JK3_COD > 722;

SELECT * FROM PROC_ACT_ORDEN_AYUDA('10795|1;10796|2;10797|3;10798|4;10799|5;10800|6;10801|7;10802|8');