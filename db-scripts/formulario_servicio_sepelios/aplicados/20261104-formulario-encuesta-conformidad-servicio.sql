-- Change: fl-encuesta-conformidad-servicio-sepelio | Task: 2.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-04
-- Nota: bloques 1 y 2 (FORMULARIO_TEMA_ITEMS_CONFIG COD_FORMULARIO=26, TEMAS 21-30) ya habían
-- quedado aplicados por un primer intento previo que falló por overflow en el bloque 3 (ver abajo).
-- Bloques 3, 4 y 5 (ITEMS_TEMAS 167-176, FORMULARIO_TEMAS_ITEMS_TEMAS, SET GENERATOR) se aplicaron
-- ahora, manualmente, en DESARROLLO. Verificado contra la base 2026-11-04: los 4 objetos quedaron
-- exactamente como define este script.
-- Requiere 01-catalogo-escalas-respuesta-cerrada.sql ya aplicado (FK a ESCALAS_RESPUESTA_CERRADA_OPC
-- vía el DATASET de los ítems TIPO='Menu').
-- IDs verificados libres al proponer este change (MAX(COD_FORMULARIO)=25, MAX(COD_TEMA)=20,
-- MAX(COD_ITEM_TEMA)=166; sin colisión de MACRO/TEMA/ITEM) — reverificar antes de aplicar si pasó
-- tiempo y pudo haber altas nuevas.
-- Rollback (INSERT de catálogo, sin archivo aparte):
--   DELETE FROM FORMULARIO_TEMAS_ITEMS_TEMAS WHERE COD_FORMULARIO = 26;
--   DELETE FROM ITEMS_TEMAS WHERE COD_ITEM_TEMA BETWEEN 167 AND 176;
--   DELETE FROM TEMAS WHERE COD_TEMA BETWEEN 21 AND 30;
--   DELETE FROM FORMULARIO_TEMA_ITEMS_CONFIG WHERE COD_FORMULARIO = 26;
--   (los SET GENERATOR de más abajo no se revierten solos: si hace falta deshacer por completo,
--    volver a fijarlos a 20 y 166 respectivamente, y solo si no se generó ningún ID nuevo en el medio)

-- 1) Plantilla de formulario (checklist). Alta manual (POR_DEFECTO_SERV_SEP=0): no se adjunta sola
--    a cada servicio de sepelio nuevo.
INSERT INTO FORMULARIO_TEMA_ITEMS_CONFIG
    (COD_FORMULARIO, DESCRIPCION, MACRO, POR_DEFECTO, POR_DEFECTO_SERV_SEP, INCLUIR_SERVICIOS_SEPELIOS, ES_DOCTOR, ES_PERIODICA, ES_FORMULARIO_CRM)
VALUES
    (26, 'CONFORMIDAD DEL SERVICIO', 'CONFSERV', 0, 0, 1, 0, 0, 0);

-- 2) Temas (categorías), IDs explícitos 21..30 (ver GEN_TEMAS al final de este script).
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (21, 'Primer contacto');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (22, 'Información y cobertura');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (23, 'Trato y respeto');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (24, 'Choferes');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (25, 'Personal de sala');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (26, 'Limpieza y Mantenimiento');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (27, 'Acompañamiento');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (28, 'Inconvenientes');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (29, 'Mejora');
INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (30, 'Destacado');

-- 3) Preguntas (ítems), IDs explícitos 167..176 (ver GEN_ITEMS_TEMAS al final).
--    TIPO='Menu' -> DATASET apunta al catálogo de escalas (script 01), CAMPO_CLAVE_DATASET=ORDEN
--    (queda en HIST_FORM_TEMAS_ITEMS_TEMAS.VALOR_NUM), CAMPO_DESC_DATASET=DESCRIPCION (VALOR_CHAR).
--    ORDER BY ORDEN DESC muestra la opción "mejor" primero (Excelente / Sí), como la pidió el cliente.
--    DESCRIPCION es VARCHAR(50): va una etiqueta corta (el texto completo de la pregunta queda en
--    ITEM, VARCHAR(200)) — primer intento de aplicar este script falló por overflow usando el texto
--    completo en DESCRIPCION (72 caracteres vs. 50 disponibles).
INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
VALUES (167, 'Atención al solicitar la asistencia', 'Menu',
        '¿Cómo fue la atención recibida al momento de solicitar la asistencia?',
        'ORDEN', 'DESCRIPCION',
        'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = 1 ORDER BY ORDEN DESC');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
VALUES (168, 'Claridad de la información y cobertura', 'Menu',
        '¿La información sobre la cobertura, el servicio y los pasos a seguir fue clara y suficiente?',
        'ORDEN', 'DESCRIPCION',
        'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = 2 ORDER BY ORDEN DESC');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
VALUES (169, 'Trato recibido de la ATC', 'Menu',
        '¿Cómo fue el trato y la atención recibida por parte de la ATC?',
        'ORDEN', 'DESCRIPCION',
        'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = 1 ORDER BY ORDEN DESC');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
VALUES (170, 'Trato recibido de los choferes', 'Menu',
        '¿Cómo fue el trato y la atención recibida por parte de los choferes?',
        'ORDEN', 'DESCRIPCION',
        'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = 1 ORDER BY ORDEN DESC');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
VALUES (171, 'Trato recibido del personal de sala', 'Menu',
        '¿Cómo fue el trato y la atención recibida por parte de las mozas y personal de servicio?',
        'ORDEN', 'DESCRIPCION',
        'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = 1 ORDER BY ORDEN DESC');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
VALUES (172, 'Limpieza de salas, baños y espacios', 'Menu',
        '¿Encontró las salas, baños y espacios comunes limpios y en buenas condiciones?',
        'ORDEN', 'DESCRIPCION',
        'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = 2 ORDER BY ORDEN DESC');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
VALUES (173, 'Acompañamiento durante el servicio', 'Menu',
        '¿Se sintió acompañado en todo momento?',
        'ORDEN', 'DESCRIPCION',
        'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = 2 ORDER BY ORDEN DESC');

-- TIPO='Lógico' y 'Memo' no usan DATASET.
INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM)
VALUES (174, 'Inconvenientes durante el servicio', 'Lógico',
        '¿Durante el servicio tuvo algún inconveniente o situación que necesitara ser solucionado?');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM)
VALUES (175, 'Mejoras sugeridas por el cliente', 'Memo',
        '¿Hay algo que considere que debemos mejorar en nuestra atención o servicio?');

INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM)
VALUES (176, 'Persona del equipo a destacar', 'Memo',
        '¿Hay alguna persona del equipo cuya atención quisiera destacar, ya sea positiva o negativamente?');

-- 4) Liga formulario + orden + tema + ítem. REQUERIDO=1 en las 10: encuesta de conformidad,
--    se espera que quede completa (si el desarrollador prefiere dejar alguna opcional, ajustar
--    antes de aplicar).
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 1, 21, 167, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 2, 22, 168, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 3, 23, 169, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 4, 24, 170, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 5, 25, 171, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 6, 26, 172, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 7, 27, 173, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 8, 28, 174, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 9, 29, 175, 1);
INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (26, 10, 30, 176, 1);

-- 5) Sincronizar generadores: el trigger CRE_TEMAS/CRE_ITEMS_TEMAS solo auto-genera el ID cuando
--    va NULL; como acá se insertó explícito, el próximo alta manual por UI (ID en NULL) debe
--    continuar desde 30/176, no desde el valor viejo (20/166).
--    Verificado al proponer este change: GEN_ID(GEN_TEMAS,0)=20, GEN_ID(GEN_ITEMS_TEMAS,0)=166 —
--    reverificar antes de aplicar si hubo altas nuevas en el medio (no bajar el generador).
SET GENERATOR GEN_TEMAS TO 30;
SET GENERATOR GEN_ITEMS_TEMAS TO 176;
