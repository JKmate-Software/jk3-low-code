-- Change: fl-encuesta-conformidad-datos-servicio | Task: 7.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: fl-encuesta-conformidad-datos-servicio | Tarea JKmate #7010 | Task: 7.3
-- El ítem 'Parentesco con el fallecido' (181 en DESARROLLO, creado como combo por el script 02 y usado
-- solo por la plantilla CONFSERV) pasa a ser un dato precargado: TIPO 'Caracter' con la variable
-- VINCSOLIC (SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE, que publica DATOSF_SERVICIO_SEPELIO). Se le
-- sacan el DATASET y los campos del combo. En CONFSERV pasa a REQUERIDO = 0, como los otros 4
-- precargados del tema 'Datos del servicio'.
--
-- Requiere el script 03 (el SP que llena SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE + backfill); sin él,
-- el ítem muestra 'N/A' en todos los servicios.
--
-- Solo para DESARROLLO. En FUTURO no se corre: el Bloque 3 de
-- docs/migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql deja directamente
-- el estado final.
--
-- Tipo: UPDATE de catálogo (2 filas). Respaldo previo en
-- rollback/03-parentesco-solicitante-llamada-a-servicio-rollback.sql.
-- Idempotente: volver a correrlo deja los mismos valores.
--
-- Revertir:
--   UPDATE ITEMS_TEMAS SET TIPO = 'Menu', COD_VARIABLE = NULL,
--     DATASET = 'SELECT * FROM PROC_GET_DOMINIO(''PARENTESCO_FAM'')',
--     CAMPO_CLAVE_DATASET = 'COD_DOMINIO', CAMPO_DESC_DATASET = 'CADENA'
--   WHERE ITEM = 'Parentesco con el fallecido';
--   UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS SET REQUERIDO = 1
--   WHERE COD_ITEM_TEMA = (SELECT COD_ITEM_TEMA FROM ITEMS_TEMAS WHERE ITEM = 'Parentesco con el fallecido')
--     AND COD_FORMULARIO = (SELECT FIRST 1 COD_FORMULARIO FROM FORMULARIO_TEMA_ITEMS_CONFIG
--                           WHERE MACRO = 'CONFSERV' ORDER BY COD_FORMULARIO);

UPDATE ITEMS_TEMAS I
SET I.TIPO = 'Caracter',
    I.COD_VARIABLE = (SELECT V.COD_VARIABLE FROM VARIABLES V WHERE V.MACRO = 'VINCSOLIC'),
    I.DATASET = NULL,
    I.CAMPO_CLAVE_DATASET = NULL,
    I.CAMPO_DESC_DATASET = NULL
WHERE I.ITEM = 'Parentesco con el fallecido'
  AND EXISTS(SELECT 1 FROM VARIABLES V WHERE V.MACRO = 'VINCSOLIC');

UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS FT
SET FT.REQUERIDO = 0
WHERE FT.COD_ITEM_TEMA = (SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Parentesco con el fallecido')
  AND FT.COD_FORMULARIO = (SELECT FIRST 1 F.COD_FORMULARIO FROM FORMULARIO_TEMA_ITEMS_CONFIG F
                           WHERE F.MACRO = 'CONFSERV' ORDER BY F.COD_FORMULARIO);

-- Verificación (esperado: 15 filas; ORDEN 4 = 'Parentesco con el fallecido', TIPO 'Caracter',
-- COD_VARIABLE 401 / VINCSOLIC, sin DATASET, REQUERIDO 0):
-- SELECT FT.ORDEN, T.TEMA, I.COD_ITEM_TEMA, I.ITEM, I.TIPO, I.COD_VARIABLE, V.MACRO, I.DATASET, FT.REQUERIDO
-- FROM FORMULARIO_TEMAS_ITEMS_TEMAS FT
-- INNER JOIN FORMULARIO_TEMA_ITEMS_CONFIG F ON F.COD_FORMULARIO = FT.COD_FORMULARIO
-- INNER JOIN TEMAS T ON T.COD_TEMA = FT.COD_TEMA
-- INNER JOIN ITEMS_TEMAS I ON I.COD_ITEM_TEMA = FT.COD_ITEM_TEMA
-- LEFT JOIN VARIABLES V ON V.COD_VARIABLE = I.COD_VARIABLE
-- WHERE F.MACRO = 'CONFSERV'
-- ORDER BY FT.ORDEN;
