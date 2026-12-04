-- Rollback de pendientes/02-parentesco-combo-confserv.sql
-- Change: fl-encuesta-conformidad-datos-servicio | Tarea JKmate #7010 | Task: 6.1
-- Estado extraído de DESARROLLO el 2026-11-30, antes de aplicar el script 02 (firebird-desarrollo).
--
-- Estado previo:
--   FORMULARIO_TEMAS_ITEMS_TEMAS (plantilla CONFSERV = COD_FORMULARIO 26):
--     COD_FORMULARIO 26 | ORDEN 4 | COD_TEMA 31 ('Datos del servicio') | COD_ITEM_TEMA 102 ('Parentesco') | REQUERIDO 1
--   Respuesta de prueba del ítem 102 (cargada el 2026-11-30, task 5.1; servicio 01996 = COD_SERVICIO_SEPELIO 60629):
--     HIST_FORM_TEMAS_ITEMS_TEMAS: COD_HIST_FORMULARIO_TEMA_ITEM 218 | COD_TEMA 31 | COD_ITEM_TEMA 102 |
--       COD_SUB_ITEM_TEMA NULL | VALOR_CHAR 'HIJO' | VALOR_NUM NULL | VALOR_FECHA NULL | VALOR_BOOLEAN 0 |
--       COD_FORMULARIO 26 | VALOR_DESCRIPCION NULL
--     SERVICIOS_SEPELIOS_HIST_FORM: COD_FORM_HIST_SERV_SEP 120 | COD_HIST_FORMULARIO_TEMA_ITEM 218
--
-- Para volver al estado previo (en este orden). Antes, borrar las respuestas que se hayan guardado
-- sobre el ítem nuevo, si las hay (mismo patrón: primero SERVICIOS_SEPELIOS_HIST_FORM, después
-- HIST_FORM_TEMAS_ITEMS_TEMAS).

UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS
SET COD_ITEM_TEMA = 102
WHERE COD_FORMULARIO = 26 AND ORDEN = 4 AND COD_TEMA = 31;

-- Opcional: el ítem nuevo, solo si ninguna plantilla lo usa.
-- DELETE FROM ITEMS_TEMAS WHERE ITEM = 'Parentesco con el fallecido';

-- Opcional: reinsertar la respuesta de prueba.
-- INSERT INTO HIST_FORM_TEMAS_ITEMS_TEMAS (COD_HIST_FORMULARIO_TEMA_ITEM, COD_TEMA, COD_ITEM_TEMA,
--   COD_SUB_ITEM_TEMA, VALOR_CHAR, VALOR_NUM, VALOR_FECHA, VALOR_BOOLEAN, COD_FORMULARIO, VALOR_DESCRIPCION)
-- VALUES (218, 31, 102, NULL, 'HIJO', NULL, NULL, 0, 26, NULL);
-- INSERT INTO SERVICIOS_SEPELIOS_HIST_FORM (COD_FORM_HIST_SERV_SEP, COD_HIST_FORMULARIO_TEMA_ITEM)
-- VALUES (120, 218);
