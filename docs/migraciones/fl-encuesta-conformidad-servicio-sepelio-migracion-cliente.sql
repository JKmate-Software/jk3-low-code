-- Migración a otra base de cliente - fl-encuesta-conformidad-servicio-sepelio
-- Origen: db-scripts/formulario_servicio_sepelios/aplicados/20261103-catalogo-escalas-respuesta-cerrada.sql
--         db-scripts/formulario_servicio_sepelios/aplicados/20261104-formulario-encuesta-conformidad-servicio.sql
--         db-scripts/formulario_servicio_sepelios/aplicados/20261127-01-tema-datos-servicio-confserv.sql (bloque 3)
--         db-scripts/formulario_servicio_sepelios/aplicados/20261130-02-parentesco-combo-confserv.sql (bloque 3)
--         db-scripts/formulario_servicio_sepelios/aplicados/20261130-04-parentesco-precargado-confserv.sql (bloques 3 y 3b, estado final)
--         db-scripts/formulario_servicio_sepelios/aplicados/20261130-03-parentesco-solicitante-llamada-a-servicio.sql
--           (bloque 5: solo el backfill; el SP PROC_LLAMADA_A_SERVICIO_SEP va por el repositorio central)
-- Change de origen: openspec/changes/archive/.../fl-encuesta-conformidad-servicio-sepelio (ver tasks.md)
--                   fl-encuesta-conformidad-datos-servicio (bloque 3, Tarea JKmate #7010)
--
-- IMPORTANTE - esto NO es un script de db-scripts/:
--   - db-scripts/<Formulario>/ es exclusivo de DESARROLLO (ver db-scripts/README.md); este archivo
--     es para aplicar manualmente en la base de UN cliente puntual, nunca lo ejecuta el agente.
--   - Cada cliente tiene su propio espacio de IDs en TEMAS/ITEMS_TEMAS/FORMULARIO_TEMA_ITEMS_CONFIG/
--     ESCALAS_RESPUESTA_CERRADA. A diferencia del script de DESARROLLO (que usó los IDs fijos 21-30/
--     167-176/26/1-2 verificados libres en ESA base), este script calcula IDs libres en runtime
--     (MAX(...)+1) para poder correr sin modificar en el cliente destino, sea cual sea su estado.
--   - Idempotente: cada bloque chequea existencia antes de crear/insertar, así que correrlo dos veces
--     no duplica nada ni rompe si una migración previa ya dejó parte aplicada.
--   - Ejecutar con el usuario/herramienta que el desarrollador use para esa base de cliente (fuera del
--     flujo de este repo: `firebird-clientes` es de solo lectura por convención de este proyecto).
--     Revisar cada bloque antes de correrlo - en especial el 2 (requiere el bloque 1 ya aplicado y
--     corregido si el cliente usa COD_ESCALA propios para algo con el mismo nombre), el 3 (requiere
--     el 2 y las variables SEPVEND, SOLICSERV, TELSOLIC, VINCSOLIC y EXTAPENOM) y el 5 (requiere el SP
--     PROC_LLAMADA_A_SERVICIO_SEP ya migrado y PROC_GET_PARENTEZCOS_FAM).
--
-- Orden del pase: bloques 1, 2, 3 y 3b -> migrar PROC_LLAMADA_A_SERVICIO_SEP por el repositorio
-- central de migraciones (ClienteFlutterMigraciones), comparándolo antes con la versión del cliente
-- (si difiere de la de DESARROLLO previa al change, aplicar allá solo las líneas "-- conformidad"
-- sobre su versión) -> bloque 5 (backfill). En el cliente NO se corren los scripts 02 ni 04 de
-- db-scripts/.
--
-- Prerrequisito de motor (NO incluido abajo): PROC_GET_LIST_VAL_ITEM_TEMA debe existir en la base
-- destino (parte del motor `generador_automatico_formularios`, compartido por todos los clientes que
-- ya usan TIPO='Menu' en checklists dinámicos - no es específico de este change). Verificar con:
--   SELECT 1 FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_GET_LIST_VAL_ITEM_TEMA';
-- Si no existe en el cliente, el bloque 4 (fallback) al final de este archivo lo crea con el mismo
-- código verificado en DESARROLLO el 2026-11-04.

SET TERM ^ ;

-- ============================================================================
-- Bloque 1: catálogo de escalas de respuesta cerrada (tablas + 2 escalas base)
-- ============================================================================
EXECUTE BLOCK
AS
BEGIN
  IF (NOT EXISTS(SELECT 1 FROM RDB$RELATIONS WHERE RDB$RELATION_NAME = 'ESCALAS_RESPUESTA_CERRADA')) THEN
    EXECUTE STATEMENT
      'CREATE TABLE ESCALAS_RESPUESTA_CERRADA (
         COD_ESCALA INTEGER NOT NULL,
         DESCRIPCION VARCHAR(50) NOT NULL,
         CONSTRAINT PK_ESCALAS_RESPUESTA_CERRADA PRIMARY KEY (COD_ESCALA)
       )';

  IF (NOT EXISTS(SELECT 1 FROM RDB$RELATIONS WHERE RDB$RELATION_NAME = 'ESCALAS_RESPUESTA_CERRADA_OPC')) THEN
    EXECUTE STATEMENT
      'CREATE TABLE ESCALAS_RESPUESTA_CERRADA_OPC (
         COD_ESCALA INTEGER NOT NULL,
         ORDEN INTEGER NOT NULL,
         DESCRIPCION VARCHAR(50) NOT NULL,
         CONSTRAINT PK_ESCALAS_RESP_CERRADA_OPC PRIMARY KEY (COD_ESCALA, ORDEN),
         CONSTRAINT FK_ESCALAS_RESP_CERRADA_OPC FOREIGN KEY (COD_ESCALA) REFERENCES ESCALAS_RESPUESTA_CERRADA (COD_ESCALA)
       )';
END
^

-- Escala "Satisfacción 5 niveles" - busca por DESCRIPCION, no por COD_ESCALA fijo (puede no ser 1
-- en el cliente destino si ya tiene otras escalas cargadas).
EXECUTE BLOCK
AS
  DECLARE VARIABLE V_COD INTEGER;
BEGIN
  IF (NOT EXISTS(SELECT 1 FROM ESCALAS_RESPUESTA_CERRADA WHERE DESCRIPCION = 'Satisfacción 5 niveles')) THEN
  BEGIN
    SELECT COALESCE(MAX(COD_ESCALA), 0) + 1 FROM ESCALAS_RESPUESTA_CERRADA INTO :V_COD;
    INSERT INTO ESCALAS_RESPUESTA_CERRADA (COD_ESCALA, DESCRIPCION) VALUES (:V_COD, 'Satisfacción 5 niveles');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 1, 'Mala');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 2, 'Regular');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 3, 'Buena');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 4, 'Muy buena');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 5, 'Excelente');
  END
END
^

-- Escala "Sí / Parcialmente / No"
EXECUTE BLOCK
AS
  DECLARE VARIABLE V_COD INTEGER;
BEGIN
  IF (NOT EXISTS(SELECT 1 FROM ESCALAS_RESPUESTA_CERRADA WHERE DESCRIPCION = 'Sí / Parcialmente / No')) THEN
  BEGIN
    SELECT COALESCE(MAX(COD_ESCALA), 0) + 1 FROM ESCALAS_RESPUESTA_CERRADA INTO :V_COD;
    INSERT INTO ESCALAS_RESPUESTA_CERRADA (COD_ESCALA, DESCRIPCION) VALUES (:V_COD, 'Sí / Parcialmente / No');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 1, 'No');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 2, 'Parcialmente');
    INSERT INTO ESCALAS_RESPUESTA_CERRADA_OPC (COD_ESCALA, ORDEN, DESCRIPCION) VALUES (:V_COD, 3, 'Sí');
  END
END
^

-- ============================================================================
-- Bloque 2: plantilla CONFORMIDAD DEL SERVICIO + 10 temas + 10 preguntas + enlace
-- (requiere bloque 1 ya aplicado: las 2 escalas deben existir por DESCRIPCION)
-- ============================================================================
EXECUTE BLOCK
AS
  DECLARE VARIABLE V_COD_FORMULARIO INTEGER;
  DECLARE VARIABLE V_ESCALA_5 INTEGER;
  DECLARE VARIABLE V_ESCALA_3 INTEGER;
  DECLARE VARIABLE V_T INTEGER;  -- COD_TEMA del tema que se está insertando
  DECLARE VARIABLE V_I INTEGER;  -- COD_ITEM_TEMA del ítem que se está insertando
  DECLARE VARIABLE V_MAX_TEMA INTEGER;
  DECLARE VARIABLE V_MAX_ITEM INTEGER;
BEGIN
  IF (EXISTS(SELECT 1 FROM FORMULARIO_TEMA_ITEMS_CONFIG WHERE MACRO = 'CONFSERV')) THEN
    EXIT; -- ya migrado a este cliente, nada para hacer

  SELECT COD_ESCALA FROM ESCALAS_RESPUESTA_CERRADA WHERE DESCRIPCION = 'Satisfacción 5 niveles' INTO :V_ESCALA_5;
  SELECT COD_ESCALA FROM ESCALAS_RESPUESTA_CERRADA WHERE DESCRIPCION = 'Sí / Parcialmente / No' INTO :V_ESCALA_3;

  -- 1) Plantilla de formulario. Alta manual (POR_DEFECTO_SERV_SEP=0): no se adjunta sola a cada
  --    SERVICIO_SEPELIO nuevo - igual que en DESARROLLO.
  SELECT COALESCE(MAX(COD_FORMULARIO), 0) + 1 FROM FORMULARIO_TEMA_ITEMS_CONFIG INTO :V_COD_FORMULARIO;
  INSERT INTO FORMULARIO_TEMA_ITEMS_CONFIG
      (COD_FORMULARIO, DESCRIPCION, MACRO, POR_DEFECTO, POR_DEFECTO_SERV_SEP, INCLUIR_SERVICIOS_SEPELIOS, ES_DOCTOR, ES_PERIODICA, ES_FORMULARIO_CRM)
  VALUES
      (:V_COD_FORMULARIO, 'CONFORMIDAD DEL SERVICIO', 'CONFSERV', 0, 0, 1, 0, 0, 0);

  -- 2) Temas + 3) preguntas + 4) enlace, tema por tema, con IDs calculados contra el máximo actual.
  SELECT COALESCE(MAX(COD_TEMA), 0) FROM TEMAS INTO :V_MAX_TEMA;
  SELECT COALESCE(MAX(COD_ITEM_TEMA), 0) FROM ITEMS_TEMAS INTO :V_MAX_ITEM;

  -- Tema 1: Primer contacto
  V_T = :V_MAX_TEMA + 1; V_I = :V_MAX_ITEM + 1;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Primer contacto');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
  VALUES (:V_I, 'Atención al solicitar la asistencia', 'Menu',
          '¿Cómo fue la atención recibida al momento de solicitar la asistencia?',
          'ORDEN', 'DESCRIPCION',
          'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = ' || :V_ESCALA_5 || ' ORDER BY ORDEN DESC');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 1, :V_T, :V_I, 1);

  -- Tema 2: Información y cobertura
  V_T = :V_MAX_TEMA + 2; V_I = :V_MAX_ITEM + 2;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Información y cobertura');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
  VALUES (:V_I, 'Claridad de la información y cobertura', 'Menu',
          '¿La información sobre la cobertura, el servicio y los pasos a seguir fue clara y suficiente?',
          'ORDEN', 'DESCRIPCION',
          'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = ' || :V_ESCALA_3 || ' ORDER BY ORDEN DESC');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 2, :V_T, :V_I, 1);

  -- Tema 3: Trato y respeto (ATC)
  V_T = :V_MAX_TEMA + 3; V_I = :V_MAX_ITEM + 3;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Trato y respeto');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
  VALUES (:V_I, 'Trato recibido de la ATC', 'Menu',
          '¿Cómo fue el trato y la atención recibida por parte de la ATC?',
          'ORDEN', 'DESCRIPCION',
          'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = ' || :V_ESCALA_5 || ' ORDER BY ORDEN DESC');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 3, :V_T, :V_I, 1);

  -- Tema 4: Choferes
  V_T = :V_MAX_TEMA + 4; V_I = :V_MAX_ITEM + 4;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Choferes');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
  VALUES (:V_I, 'Trato recibido de los choferes', 'Menu',
          '¿Cómo fue el trato y la atención recibida por parte de los choferes?',
          'ORDEN', 'DESCRIPCION',
          'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = ' || :V_ESCALA_5 || ' ORDER BY ORDEN DESC');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 4, :V_T, :V_I, 1);

  -- Tema 5: Personal de sala
  V_T = :V_MAX_TEMA + 5; V_I = :V_MAX_ITEM + 5;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Personal de sala');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
  VALUES (:V_I, 'Trato recibido del personal de sala', 'Menu',
          '¿Cómo fue el trato y la atención recibida por parte de las mozas y personal de servicio?',
          'ORDEN', 'DESCRIPCION',
          'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = ' || :V_ESCALA_5 || ' ORDER BY ORDEN DESC');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 5, :V_T, :V_I, 1);

  -- Tema 6: Limpieza y Mantenimiento
  V_T = :V_MAX_TEMA + 6; V_I = :V_MAX_ITEM + 6;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Limpieza y Mantenimiento');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
  VALUES (:V_I, 'Limpieza de salas, baños y espacios', 'Menu',
          '¿Encontró las salas, baños y espacios comunes limpios y en buenas condiciones?',
          'ORDEN', 'DESCRIPCION',
          'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = ' || :V_ESCALA_3 || ' ORDER BY ORDEN DESC');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 6, :V_T, :V_I, 1);

  -- Tema 7: Acompañamiento
  V_T = :V_MAX_TEMA + 7; V_I = :V_MAX_ITEM + 7;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Acompañamiento');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, CAMPO_CLAVE_DATASET, CAMPO_DESC_DATASET, DATASET)
  VALUES (:V_I, 'Acompañamiento durante el servicio', 'Menu',
          '¿Se sintió acompañado en todo momento?',
          'ORDEN', 'DESCRIPCION',
          'SELECT ORDEN, DESCRIPCION FROM ESCALAS_RESPUESTA_CERRADA_OPC WHERE COD_ESCALA = ' || :V_ESCALA_3 || ' ORDER BY ORDEN DESC');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 7, :V_T, :V_I, 1);

  -- Tema 8: Inconvenientes (TIPO='Lógico', sin DATASET)
  V_T = :V_MAX_TEMA + 8; V_I = :V_MAX_ITEM + 8;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Inconvenientes');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM)
  VALUES (:V_I, 'Inconvenientes durante el servicio', 'Lógico',
          '¿Durante el servicio tuvo algún inconveniente o situación que necesitara ser solucionado?');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 8, :V_T, :V_I, 1);

  -- Tema 9: Mejora (TIPO='Memo', sin DATASET)
  V_T = :V_MAX_TEMA + 9; V_I = :V_MAX_ITEM + 9;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Mejora');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM)
  VALUES (:V_I, 'Mejoras sugeridas por el cliente', 'Memo',
          '¿Hay algo que considere que debemos mejorar en nuestra atención o servicio?');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 9, :V_T, :V_I, 1);

  -- Tema 10: Destacado (TIPO='Memo', sin DATASET)
  V_T = :V_MAX_TEMA + 10; V_I = :V_MAX_ITEM + 10;
  INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_T, 'Destacado');
  INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM)
  VALUES (:V_I, 'Persona del equipo a destacar', 'Memo',
          '¿Hay alguna persona del equipo cuya atención quisiera destacar, ya sea positiva o negativamente?');
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO) VALUES (:V_COD_FORMULARIO, 10, :V_T, :V_I, 1);

  -- 5) Sincronizar generadores: igual motivo que en DESARROLLO (script 02) - el trigger
  --    CRE_TEMAS/CRE_ITEMS_TEMAS solo auto-genera el ID cuando va NULL; el próximo alta manual por UI
  --    debe continuar desde el nuevo máximo, no desde el valor viejo.
  EXECUTE STATEMENT 'SET GENERATOR GEN_TEMAS TO ' || (:V_MAX_TEMA + 10);
  EXECUTE STATEMENT 'SET GENERATOR GEN_ITEMS_TEMAS TO ' || (:V_MAX_ITEM + 10);
END
^

-- ============================================================================
-- Bloque 3: tema "Datos del servicio" al principio de la plantilla CONFSERV
-- Change: fl-encuesta-conformidad-datos-servicio (Tarea JKmate #7010). Deja directamente el estado
-- final que en DESARROLLO resultó de tres scripts: aplicados/20261127-01-tema-datos-servicio-confserv.sql
-- (tema e ítems) + aplicados/20261130-02-parentesco-combo-confserv.sql (parentesco como combo) +
-- aplicados/20261130-04-parentesco-precargado-confserv.sql (parentesco precargado con VINCSOLIC). En
-- el cliente NO se corren los scripts 02 ni 04: este bloque ya crea el parentesco precargado.
-- Requiere el bloque 2 ya aplicado (plantilla MACRO = 'CONFSERV') y las variables de sistema
-- SEPVEND, SOLICSERV, TELSOLIC, VINCSOLIC y EXTAPENOM (COD_CAT_VARIABLE 15, las completa
-- DATOSF_SERVICIO_SEPELIO). Antes de correrlo, verificar en el cliente:
--   SELECT MACRO, COD_VARIABLE FROM VARIABLES
--   WHERE MACRO IN ('SEPVEND','SOLICSERV','TELSOLIC','VINCSOLIC','EXTAPENOM');
--   (deben venir las 5; si falta alguna, el ítem queda sin precarga)
-- Idempotente: si el tema ya está enlazado a la plantilla, no hace nada. Corre los temas existentes
-- 5 posiciones (ORDEN 1-10 -> 6-15) y enlaza el tema nuevo en ORDEN 1-5.
-- ============================================================================
EXECUTE BLOCK
AS
  DECLARE VARIABLE V_COD_FORMULARIO INTEGER;
  DECLARE VARIABLE V_COD_TEMA INTEGER;
  DECLARE VARIABLE V_ITEM_PERSONAL INTEGER;
  DECLARE VARIABLE V_ITEM_SOLICITANTE INTEGER;
  DECLARE VARIABLE V_ITEM_TELEFONO INTEGER;
  DECLARE VARIABLE V_ITEM_PARENTESCO INTEGER;
  DECLARE VARIABLE V_ITEM_FALLECIDO INTEGER;
  DECLARE VARIABLE V_VAR_PERSONAL INTEGER;
  DECLARE VARIABLE V_VAR_SOLICITANTE INTEGER;
  DECLARE VARIABLE V_VAR_TELEFONO INTEGER;
  DECLARE VARIABLE V_VAR_PARENTESCO INTEGER;
  DECLARE VARIABLE V_VAR_FALLECIDO INTEGER;
  DECLARE VARIABLE V_AUX BIGINT;
BEGIN
  SELECT FIRST 1 F.COD_FORMULARIO
  FROM FORMULARIO_TEMA_ITEMS_CONFIG F
  WHERE F.MACRO = 'CONFSERV'
  ORDER BY F.COD_FORMULARIO
  INTO :V_COD_FORMULARIO;

  IF (V_COD_FORMULARIO IS NULL) THEN
    EXIT; -- base sin la encuesta de conformidad: nada para hacer

  IF (EXISTS(SELECT 1
             FROM FORMULARIO_TEMAS_ITEMS_TEMAS FT
             INNER JOIN TEMAS T ON T.COD_TEMA = FT.COD_TEMA
             WHERE FT.COD_FORMULARIO = :V_COD_FORMULARIO
               AND T.TEMA = 'Datos del servicio')) THEN
    EXIT; -- ya aplicado

  SELECT FIRST 1 V.COD_VARIABLE FROM VARIABLES V WHERE V.MACRO = 'SEPVEND' INTO :V_VAR_PERSONAL;
  SELECT FIRST 1 V.COD_VARIABLE FROM VARIABLES V WHERE V.MACRO = 'SOLICSERV' INTO :V_VAR_SOLICITANTE;
  SELECT FIRST 1 V.COD_VARIABLE FROM VARIABLES V WHERE V.MACRO = 'TELSOLIC' INTO :V_VAR_TELEFONO;
  SELECT FIRST 1 V.COD_VARIABLE FROM VARIABLES V WHERE V.MACRO = 'VINCSOLIC' INTO :V_VAR_PARENTESCO;
  SELECT FIRST 1 V.COD_VARIABLE FROM VARIABLES V WHERE V.MACRO = 'EXTAPENOM' INTO :V_VAR_FALLECIDO;

  -- 1) Tema (reusa si ya existe por nombre)
  SELECT T.COD_TEMA FROM TEMAS T WHERE T.TEMA = 'Datos del servicio' INTO :V_COD_TEMA;
  IF (V_COD_TEMA IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(T.COD_TEMA), 0) + 1 FROM TEMAS T INTO :V_COD_TEMA;
    INSERT INTO TEMAS (COD_TEMA, TEMA) VALUES (:V_COD_TEMA, 'Datos del servicio');
  END

  -- 2) Ítems (reusa si ya existen por texto)
  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Personal que cargó la llamada/servicio' INTO :V_ITEM_PERSONAL;
  IF (V_ITEM_PERSONAL IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_PERSONAL;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, COD_VARIABLE)
    VALUES (:V_ITEM_PERSONAL, 'Personal que cargó el servicio', 'Caracter',
            'Personal que cargó la llamada/servicio', :V_VAR_PERSONAL);
  END

  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Nombre completo del solicitante del servicio' INTO :V_ITEM_SOLICITANTE;
  IF (V_ITEM_SOLICITANTE IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_SOLICITANTE;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, COD_VARIABLE)
    VALUES (:V_ITEM_SOLICITANTE, 'Nombre del solicitante', 'Caracter',
            'Nombre completo del solicitante del servicio', :V_VAR_SOLICITANTE);
  END

  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Teléfono del solicitante del servicio' INTO :V_ITEM_TELEFONO;
  IF (V_ITEM_TELEFONO IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_TELEFONO;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, COD_VARIABLE)
    VALUES (:V_ITEM_TELEFONO, 'Teléfono del solicitante', 'Caracter',
            'Teléfono del solicitante del servicio', :V_VAR_TELEFONO);
  END

  -- Parentesco: precargado con VINCSOLIC (SERVICIO_SEPELIO.PARENTESCO_SOLICITANTE, que llena
  -- PROC_LLAMADA_A_SERVICIO_SEP desde la llamada). No se reusa el ítem 'Parentesco' de texto libre que
  -- pueda existir en el cliente. Si el ítem ya existe como combo (versión anterior de este bloque), lo
  -- corrige el bloque 3b.
  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Parentesco con el fallecido' INTO :V_ITEM_PARENTESCO;
  IF (V_ITEM_PARENTESCO IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_PARENTESCO;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, COD_VARIABLE)
    VALUES (:V_ITEM_PARENTESCO, 'Parentesco con el fallecido', 'Caracter',
            'Parentesco con el fallecido', :V_VAR_PARENTESCO);
  END

  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Nombre completo del fallecido' INTO :V_ITEM_FALLECIDO;
  IF (V_ITEM_FALLECIDO IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_FALLECIDO;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, COD_VARIABLE)
    VALUES (:V_ITEM_FALLECIDO, 'Nombre del fallecido', 'Caracter',
            'Nombre completo del fallecido', :V_VAR_FALLECIDO);
  END

  -- 3) Correr los temas actuales 5 posiciones (rango auxiliar +1000 por la PK COD_FORMULARIO, ORDEN)
  UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS SET ORDEN = ORDEN + 1000 WHERE COD_FORMULARIO = :V_COD_FORMULARIO;
  UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS SET ORDEN = ORDEN - 995 WHERE COD_FORMULARIO = :V_COD_FORMULARIO AND ORDEN > 1000;

  -- 4) Enlace del tema nuevo en ORDEN 1..5. Los 5 son precargados: REQUERIDO 0.
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 1, :V_COD_TEMA, :V_ITEM_PERSONAL, 0);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 2, :V_COD_TEMA, :V_ITEM_SOLICITANTE, 0);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 3, :V_COD_TEMA, :V_ITEM_TELEFONO, 0);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 4, :V_COD_TEMA, :V_ITEM_PARENTESCO, 0);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 5, :V_COD_TEMA, :V_ITEM_FALLECIDO, 0);

  -- 5) Generadores: se adelantan al máximo actual si quedaron atrás (nunca se bajan).
  SELECT MAX(T.COD_TEMA) - GEN_ID(GEN_TEMAS, 0) FROM TEMAS T INTO :V_AUX;
  IF (V_AUX > 0) THEN
    V_AUX = GEN_ID(GEN_TEMAS, :V_AUX);
  SELECT MAX(I.COD_ITEM_TEMA) - GEN_ID(GEN_ITEMS_TEMAS, 0) FROM ITEMS_TEMAS I INTO :V_AUX;
  IF (V_AUX > 0) THEN
    V_AUX = GEN_ID(GEN_ITEMS_TEMAS, :V_AUX);
END
^

SET TERM ; ^

-- ============================================================================
-- Bloque 3b: parentesco precargado si el cliente ya tenía el ítem como combo
-- Solo hace algo si una versión anterior del bloque 3 dejó 'Parentesco con el fallecido' como
-- TIPO 'Menu' (combo de PARENTESCO_FAM). Lo pasa a 'Caracter' con VINCSOLIC y REQUERIDO 0 en CONFSERV,
-- igual que aplicados/20261130-04-parentesco-precargado-confserv.sql en DESARROLLO. Idempotente.
-- ============================================================================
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

-- Verificación de los bloques 3 y 3b (esperado: 15 filas, ORDEN 1-5 tema 'Datos del servicio', todos
-- REQUERIDO 0; ORDEN 4 = 'Parentesco con el fallecido' con TIPO 'Caracter' y la variable VINCSOLIC):
-- SELECT FT.ORDEN, T.TEMA, I.ITEM, I.TIPO, I.COD_VARIABLE, FT.REQUERIDO
-- FROM FORMULARIO_TEMAS_ITEMS_TEMAS FT
-- INNER JOIN FORMULARIO_TEMA_ITEMS_CONFIG F ON F.COD_FORMULARIO = FT.COD_FORMULARIO
-- INNER JOIN TEMAS T ON T.COD_TEMA = FT.COD_TEMA
-- INNER JOIN ITEMS_TEMAS I ON I.COD_ITEM_TEMA = FT.COD_ITEM_TEMA
-- WHERE F.MACRO = 'CONFSERV'
-- ORDER BY FT.ORDEN;

-- ============================================================================
-- Bloque 5: backfill del parentesco del solicitante en los servicios ya convertidos desde una llamada
-- Change: fl-encuesta-conformidad-datos-servicio. Igual a la sentencia 2 de
-- aplicados/20261130-03-parentesco-solicitante-llamada-a-servicio.sql en DESARROLLO.
-- Correr DESPUÉS de migrar PROC_LLAMADA_A_SERVICIO_SEP (si no, los servicios que se conviertan en el
-- medio quedan sin parentesco hasta volver a correr este bloque; es idempotente: solo toca los NULL).
-- Antes de correrlo, en el cliente:
--   SELECT 1 FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_GET_PARENTEZCOS_FAM';
--   (debe existir; es la lista del select parent_solic de abm/llamada_dat_per)
--   Cuántos servicios toca y cuántos tienen inhumación: el UPDATE dispara TR_SERVICIO_SEPELIO_BI,
--   que reescribe los datos del autorizante en INHUMACION (en DESARROLLO no tocó ninguno):
--   SELECT COUNT(*) SERVICIOS,
--          SUM(IIF(EXISTS(SELECT 1 FROM SERVICIOS_SEPELIOS_EXTINTOS E
--                         WHERE E.COD_SERVICIO_SEPELIO = SS.COD_SERVICIO_SEPELIO
--                           AND E.COD_INHUMACION IS NOT NULL), 1, 0)) CON_INHUMACION
--   FROM SERVICIO_SEPELIO SS
--   WHERE SS.PARENTESCO_SOLICITANTE IS NULL
--     AND SS.COD_SERVICIO_SEPELIO IN (
--         SELECT L.COD_SERVICIO_SEPELIO FROM CALL_CENTER_LLAMADAS L
--         WHERE L.COD_SERVICIO_SEPELIO IS NOT NULL
--           AND TRIM(L.PARENTESCO_SOLICITANTE) IN (SELECT P.CADENA FROM PROC_GET_PARENTEZCOS_FAM P));
--   Si CON_INHUMACION > 0, revisarlo con el cliente antes de correr el bloque.
-- ============================================================================
UPDATE SERVICIO_SEPELIO SS
SET SS.PARENTESCO_SOLICITANTE = (
      SELECT FIRST 1 TRIM(L.PARENTESCO_SOLICITANTE)
      FROM CALL_CENTER_LLAMADAS L
      WHERE L.COD_SERVICIO_SEPELIO = SS.COD_SERVICIO_SEPELIO
        AND TRIM(L.PARENTESCO_SOLICITANTE) IN (SELECT P.CADENA FROM PROC_GET_PARENTEZCOS_FAM P)
      ORDER BY L.COD_LLAMADA DESC)
WHERE SS.PARENTESCO_SOLICITANTE IS NULL
  AND SS.COD_SERVICIO_SEPELIO IN (
      SELECT L.COD_SERVICIO_SEPELIO
      FROM CALL_CENTER_LLAMADAS L
      WHERE L.COD_SERVICIO_SEPELIO IS NOT NULL
        AND TRIM(L.PARENTESCO_SOLICITANTE) IN (SELECT P.CADENA FROM PROC_GET_PARENTEZCOS_FAM P));

-- Verificación del bloque 5 (esperado: CON_PAR_SOL = IGUALES):
-- SELECT COUNT(S.PARENTESCO_SOLICITANTE) CON_PAR_SOL,
--        SUM(IIF(S.PARENTESCO_SOLICITANTE = TRIM(L.PARENTESCO_SOLICITANTE), 1, 0)) IGUALES
-- FROM SERVICIO_SEPELIO S
-- LEFT JOIN CALL_CENTER_LLAMADAS L ON L.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
-- WHERE S.PARENTESCO_SOLICITANTE IS NOT NULL;

-- ============================================================================
-- Bloque 4 (fallback, NO correr salvo que la verificación de PROC_GET_LIST_VAL_ITEM_TEMA del
-- encabezado haya dado negativo en el cliente destino): recrea el procedure del motor que resuelve
-- el combo de TIPO='Menu' contra el DATASET de cada ítem. Mismo código verificado en DESARROLLO.
-- ============================================================================
-- SET TERM ^ ;
-- CREATE OR ALTER PROCEDURE PROC_GET_LIST_VAL_ITEM_TEMA (
--     COD_ITEM_TEMA INTEGER
-- ) RETURNS (
--     VALOR VARCHAR(100),
--     TEXTO VARCHAR(300)
-- )
-- AS
--   DECLARE VARIABLE DATASET BLOB SUB_TYPE 1 SEGMENT SIZE 80;
--   DECLARE VARIABLE CAMPO_CLAVE_DATASET VARCHAR(50);
--   DECLARE VARIABLE CAMPO_DESC_DATASET  VARCHAR(50);
--   DECLARE VARIABLE SSQL VARCHAR(8000); -- T_TEXTO en DESARROLLO; ajustar al dominio real del cliente si difiere
-- BEGIN
--     SELECT FIRST 1
--       I.DATASET,
--       I.CAMPO_CLAVE_DATASET,
--       I.CAMPO_DESC_DATASET
--     FROM ITEMS_TEMAS I
--     WHERE I.COD_ITEM_TEMA = :COD_ITEM_TEMA
--     INTO
--       :DATASET,
--       :CAMPO_CLAVE_DATASET,
--       :CAMPO_DESC_DATASET;
--
--     SSQL = 'SELECT A.' || :CAMPO_CLAVE_DATASET || ' AS VALOR, A.' || :CAMPO_DESC_DATASET || ' AS TEXTO ';
--     SSQL = :SSQL || ' FROM (' || :DATASET || ') A';
--
--     FOR
--       EXECUTE STATEMENT :SSQL
--       INTO :VALOR, :TEXTO
--     DO
--     BEGIN
--       SUSPEND;
--     END
-- END
-- ^
-- SET TERM ; ^
