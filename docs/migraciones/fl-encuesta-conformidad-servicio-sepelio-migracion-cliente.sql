-- Migración a otra base de cliente — fl-encuesta-conformidad-servicio-sepelio
-- Origen: db-scripts/formulario_servicio_sepelios/aplicados/20261103-catalogo-escalas-respuesta-cerrada.sql
--         db-scripts/formulario_servicio_sepelios/aplicados/20261104-formulario-encuesta-conformidad-servicio.sql
-- Change de origen: openspec/changes/archive/.../fl-encuesta-conformidad-servicio-sepelio (ver tasks.md)
--
-- IMPORTANTE — esto NO es un script de db-scripts/:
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
--     Revisar cada bloque antes de correrlo — en especial el 3 (requiere el bloque 1 ya aplicado y
--     corregido si el cliente usa COD_ESCALA propios para algo con el mismo nombre).
--
-- Prerrequisito de motor (NO incluido abajo): PROC_GET_LIST_VAL_ITEM_TEMA debe existir en la base
-- destino (parte del motor `generador_automatico_formularios`, compartido por todos los clientes que
-- ya usan TIPO='Menu' en checklists dinámicos — no es específico de este change). Verificar con:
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

-- Escala "Satisfacción 5 niveles" — busca por DESCRIPCION, no por COD_ESCALA fijo (puede no ser 1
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
  --    SERVICIO_SEPELIO nuevo — igual que en DESARROLLO.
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

  -- 5) Sincronizar generadores: igual motivo que en DESARROLLO (script 02) — el trigger
  --    CRE_TEMAS/CRE_ITEMS_TEMAS solo auto-genera el ID cuando va NULL; el próximo alta manual por UI
  --    debe continuar desde el nuevo máximo, no desde el valor viejo.
  EXECUTE STATEMENT 'SET GENERATOR GEN_TEMAS TO ' || (:V_MAX_TEMA + 10);
  EXECUTE STATEMENT 'SET GENERATOR GEN_ITEMS_TEMAS TO ' || (:V_MAX_ITEM + 10);
END
^

SET TERM ; ^

-- ============================================================================
-- Bloque 3 (fallback, NO correr salvo que la verificación de PROC_GET_LIST_VAL_ITEM_TEMA del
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
