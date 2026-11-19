-- Change: documentacion-ayuda-asistida | Task: 2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 02 - Ayuda asistida de abm/PeriodosConciliacionesBancarias (AYUDAS_ASISTIDAS_JK3 11174592)
-- Change: documentacion-ayuda-asistida | Task: 2 | Base destino: DESARROLLO
-- Pedido del desarrollador (2026-11-18): actualizar la ayuda que ve el cliente dentro del formulario
-- con los rótulos, el orden y las reglas del change dreg-periodos-conciliacion-abm-entendible.
-- Sin change de OpenSpec.
-- 1) PROC_ACT_ORDEN_AYUDA reordena (UPDATE en el lugar) las versiones vigentes de los 8 pasos según
--    la pantalla nueva. Respaldo: rollback/02-AYUDA_ASISTIDA_PERIODOS-rollback.sql.
-- 2) PROC_UPD_AYUDAS_ASIS / PROC_UPD_DET_AYUDAS_ASIS insertan una versión nueva de la cabecera y de
--    cada paso (heredan el orden nuevo; conservan controles y el checkout vigente del desarrollador
--    1117460, a pedido). Textos en HTML con entidades.

SELECT * FROM PROC_ACT_ORDEN_AYUDA('10795|1;10796|2;10798|3;10799|4;10802|5;10800|6;10801|7;10797|8');

SELECT * FROM PROC_UPD_AYUDAS_ASIS(11174592, 1111210214, 'Períodos de Conciliaciones Bancarias', '',
  '<p>Abra un per&iacute;odo de conciliaci&oacute;n por cuenta bancaria, normalmente uno por mes. Indica qu&eacute; extracto del banco se va a conciliar y qu&eacute; movimientos del sistema se traen para cruzarlo.</p><p>Arriba est&aacute; la <b>Gu&iacute;a r&aacute;pida del per&iacute;odo</b> con un ejemplo. Al guardar se valida que las fechas sean coherentes, que el extracto no se superponga con otro per&iacute;odo de la misma cuenta y que el per&iacute;odo no est&eacute; cerrado.</p>',
  1117461, 1, '', 1, 0);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745351, 11174592, 111121375, 1111210214, NULL, NULL,
  'Cuenta bancaria', '',
  '<p>Cuenta de fondos del sistema que se va a conciliar. Es obligatoria. Junto al t&iacute;tulo de la secci&oacute;n se ve el estado del per&iacute;odo: <b>Nuevo</b>, <b>Abierto</b> o <b>Cerrado</b> (con fecha y saldo final).</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745352, 11174592, 111121376, 1111210214, NULL, NULL,
  'Banco', '',
  '<p>Se completa solo con el banco de la cuenta elegida.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745354, 11174592, 111121379, 1111210214, NULL, NULL,
  'Desde (fecha inicial del extracto)', '',
  '<p>Primera fecha que cubre el extracto o cartola del banco. Es obligatoria.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745355, 11174592, 111121378, 1111210214, NULL, NULL,
  'Hasta (fecha final del extracto)', '',
  '<p>&Uacute;ltima fecha del extracto. Es obligatoria. Al cargarla, si &laquo;Hasta (movimientos del sistema)&raquo; est&aacute; vac&iacute;o, se completa con la misma fecha. El extracto no puede superponerse con otro per&iacute;odo de la misma cuenta.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745358, 11174592, 111121384, 1111210214, NULL, NULL,
  'Saldo inicial según el extracto', '',
  '<p>Saldo con el que empieza el extracto del banco. Si la cuenta est&aacute; en sobregiro, ingr&eacute;selo con signo menos.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745356, 11174592, 111121388, 1111210214, NULL, NULL,
  'Desde (movimientos del sistema)', '',
  '<p>Desde qu&eacute; fecha se traen los movimientos de fondos del sistema para cruzar con el banco; normalmente, la del movimiento m&aacute;s antiguo todav&iacute;a sin conciliar. Es opcional.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745357, 11174592, 111121387, 1111210214, NULL, NULL,
  'Hasta (movimientos del sistema)', '',
  '<p>Hasta qu&eacute; fecha se traen los movimientos del sistema; normalmente, el fin del extracto. Es obligatoria. Los movimientos ya conciliados no vuelven a aparecer.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111745353, 11174592, 111121377, 1111210214, NULL, NULL,
  'Saldo final solo con la cartola importada', '',
  '<p>Opci&oacute;n avanzada: d&eacute;jela sin marcar salvo indicaci&oacute;n de soporte. Sin marcar, el saldo final de la cartola suma lo importado y los movimientos ya confirmados del per&iacute;odo; marcada, solo lo importado.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
