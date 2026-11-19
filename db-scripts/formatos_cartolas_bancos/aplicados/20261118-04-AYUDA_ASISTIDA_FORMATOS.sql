-- Change: documentacion-ayuda-asistida | Task: 1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 04 - Ayuda asistida de abm/formatos_cartolas_bancos (AYUDAS_ASISTIDAS_JK3 11174483)
-- Change: documentacion-ayuda-asistida | Task: 1 | Base destino: DESARROLLO
-- Pedido del desarrollador (2026-11-18): actualizar la ayuda que ve el cliente dentro del formulario
-- con los rótulos y reglas del change dreg-formatos-cartola-abm-entendible. Sin change de OpenSpec.
-- Inserta una versión nueva de la cabecera y de los 9 pasos con PROC_UPD_AYUDAS_ASIS /
-- PROC_UPD_DET_AYUDAS_ASIS (no pisa versiones anteriores; conserva orden, controles y el checkout
-- vigente del desarrollador 1117460, a pedido). Textos en HTML con entidades.
-- Inverso: DELETE FROM DET_AYUDAS_ASISTIDAS_JK3 WHERE COD_AYUDA_ASISTIDA_JK3 = 11174483
--   AND COD_DESARROLLADOR_MODIFICA = 1117461 AND COD_MODIFICACION IN (3, 4);
--   DELETE FROM AYUDAS_ASISTIDAS_JK3 WHERE COD_AYUDA_ASISTIDA_JK3 = 11174483 AND COD_AYUDA_ASISTIDA_JK3_COD > 556;

SELECT * FROM PROC_UPD_AYUDAS_ASIS(11174483, 100841252, 'Formatos Cartolas Bancos', '',
  '<p>Defina c&oacute;mo leer el archivo (cartola) que env&iacute;a cada banco: en qu&eacute; columna viene la fecha, el importe, la descripci&oacute;n y los dem&aacute;s datos. El formato se usa despu&eacute;s en <b>Importar Cartola</b>.</p><p>Arriba de la grilla est&aacute; la <b>Gu&iacute;a r&aacute;pida del formato</b> con los tres casos de importe. Al guardar, el sistema revisa el formato completo y muestra todos los problemas juntos.</p>',
  1117461, 1, '', 1, 0);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744349, 11174483, 100843620, 100841252, NULL, NULL,
  'Formato', '',
  '<p>Nombre con el que va a identificar el formato, por ejemplo <i>Banco Estado - cuenta corriente</i>.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744350, 11174483, 100843621, 100841252, NULL, NULL,
  'Tipo de archivo (informativo)', '',
  '<p>Dato descriptivo del tipo de archivo. No cambia c&oacute;mo se lee el archivo.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 4, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744351, 11174483, 100843622, 100841252, NULL, NULL,
  'Banco', '',
  '<p>Banco al que pertenece el formato. Es obligatorio.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744352, 11174483, 100843624, 100841252, NULL, NULL,
  'Líneas de encabezado a saltar', '',
  '<p>Cantidad de l&iacute;neas del principio del archivo que no son movimientos (t&iacute;tulos, saldos, encabezados de columnas). Se descartan al importar.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744353, 11174483, 100843623, 100841252, NULL, NULL,
  'Separador de columnas', '',
  '<p>Car&aacute;cter que separa las columnas en cada l&iacute;nea del archivo, por ejemplo <b>;</b> o <b>,</b>. Es obligatorio.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 4, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744354, 11174483, 111746315, 100841252, NULL, NULL,
  'Caracteres a quitar al final de cada línea', '',
  '<p>Cantidad de caracteres que se eliminan al final de cada l&iacute;nea antes de separarla en columnas. Normalmente 0.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744355, 11174483, 111746317, 100841252, NULL, NULL,
  'Caracteres a quitar al inicio de cada línea', '',
  '<p>Cantidad de caracteres que se eliminan al inicio de cada l&iacute;nea antes de separarla en columnas. Normalmente 0.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744356, 11174483, 111746316, 100841252, NULL, NULL,
  'Comillas que encierran los textos', '',
  '<p>Si el banco encierra los textos entre comillas (por ejemplo <b>&quot;</b>), ind&iacute;quelas aqu&iacute; para que no queden en los datos importados. Si no las usa, d&eacute;jelo vac&iacute;o.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
SELECT * FROM PROC_UPD_DET_AYUDAS_ASIS(111744357, 11174483, 100845807, 100841252, NULL, NULL,
  'Columnas del archivo', '',
  '<p>Una fila por cada columna del archivo que quiera importar:</p><ul><li><b>Columna del archivo</b>: posici&oacute;n de la columna (1 = primera).</li><li><b>Dato que contiene</b>: elija de la lista qu&eacute; trae esa columna (fecha, d&eacute;bito, cr&eacute;dito, descripci&oacute;n...). El tipo de dato se completa solo.</li><li>En el idioma del banco: <b>DEBE</b> = d&eacute;bito o cargo (sale dinero) y <b>HABER</b> = cr&eacute;dito o abono (entra dinero).</li><li>La fecha necesita su separador y su formato; los importes, el separador decimal.</li></ul><p>Al guardar se valida todo el formato: columnas repetidas, datos que no son de la lista, y que haya fecha e importe.</p>',
  '', NULL, NULL, NULL, CURRENT_TIMESTAMP, 3, 1117461, 1, NULL, NULL, NULL, NULL, NULL, NULL);
