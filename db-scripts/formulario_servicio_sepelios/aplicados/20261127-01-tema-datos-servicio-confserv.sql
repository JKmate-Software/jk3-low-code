-- Change: fl-encuesta-conformidad-datos-servicio | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-27
-- Change: fl-encuesta-conformidad-datos-servicio | Tarea JKmate #7010
-- Agrega el tema "Datos del servicio" como primer tema de la plantilla CONFSERV (encuesta de
-- conformidad del servicio) y corre los temas existentes 5 posiciones.
--
-- Tipo: datos de catálogo + UPDATE de ORDEN sobre filas existentes (destructivo: respaldo previo en
-- rollback/01-tema-datos-servicio-confserv-rollback.sql, task 1.1).
--
-- Sirve para cualquier base (DESARROLLO y FUTURO): busca la plantilla por MACRO = 'CONFSERV', reusa
-- tema e ítems si ya existen (TEMAS.TEMA e ITEMS_TEMAS.ITEM son UNIQUE) y calcula los IDs nuevos con
-- MAX + 1. Idempotente: si el tema ya está enlazado a la plantilla, no hace nada. Si la base no tiene
-- la plantilla CONFSERV, tampoco hace nada (verificar con la consulta del final).
--
-- Ítems del tema (ITEMS_TEMAS.COD_VARIABLE -> VARIABLES, los precarga PROC_GET_VALORES_VARIABLE con lo
-- que deja DATOSF_SERVICIO_SEPELIO):
--   ORDEN 1  Personal que cargó la llamada/servicio   SEPVEND   (VENDEDOR.NOMBRE de SERVICIO_SEPELIO.COD_VENDEDOR)
--   ORDEN 2  Nombre completo del solicitante...        SOLICSERV (CLIENTES.NOMBRE de COD_SOLICITANTE)
--   ORDEN 3  Teléfono del solicitante...               TELSOLIC
--   ORDEN 4  Parentesco                                 sin variable, ítem existente 'Parentesco' (102 en DESARROLLO), obligatorio
--   ORDEN 5  Nombre completo del fallecido              EXTAPENOM (EXTINTOS.APELLIDO_NOMBRE)
-- Las variables se buscan por MACRO, no por COD_VARIABLE fijo.
--
-- Revertir (con el respaldo de rollback/ a mano, en este orden):
--   DELETE FROM FORMULARIO_TEMAS_ITEMS_TEMAS
--    WHERE COD_FORMULARIO = <plantilla CONFSERV>
--      AND COD_TEMA = (SELECT COD_TEMA FROM TEMAS WHERE TEMA = 'Datos del servicio');
--   UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS SET ORDEN = ORDEN - 5 WHERE COD_FORMULARIO = <plantilla CONFSERV>;
--   DELETE FROM ITEMS_TEMAS WHERE ITEM IN ('Personal que cargó la llamada/servicio',
--     'Nombre completo del solicitante del servicio', 'Teléfono del solicitante del servicio',
--     'Nombre completo del fallecido');   -- solo si ninguna otra plantilla los usa
--   DELETE FROM TEMAS WHERE TEMA = 'Datos del servicio';   -- ídem
-- Los generadores GEN_TEMAS / GEN_ITEMS_TEMAS no se bajan.

SET TERM ^ ;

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

  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Parentesco' INTO :V_ITEM_PARENTESCO;
  IF (V_ITEM_PARENTESCO IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_PARENTESCO;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM)
    VALUES (:V_ITEM_PARENTESCO, 'Parentesco', 'Caracter', 'Parentesco');
  END

  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Nombre completo del fallecido' INTO :V_ITEM_FALLECIDO;
  IF (V_ITEM_FALLECIDO IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_FALLECIDO;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, COD_VARIABLE)
    VALUES (:V_ITEM_FALLECIDO, 'Nombre del fallecido', 'Caracter',
            'Nombre completo del fallecido', :V_VAR_FALLECIDO);
  END

  -- 3) Correr los temas actuales 5 posiciones. PK (COD_FORMULARIO, ORDEN): se pasa por un rango
  --    auxiliar (+1000) para no chocar fila contra fila durante el UPDATE.
  UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS SET ORDEN = ORDEN + 1000 WHERE COD_FORMULARIO = :V_COD_FORMULARIO;
  UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS SET ORDEN = ORDEN - 995 WHERE COD_FORMULARIO = :V_COD_FORMULARIO AND ORDEN > 1000;

  -- 4) Enlace del tema nuevo en ORDEN 1..5. Precargados no obligatorios; Parentesco obligatorio.
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 1, :V_COD_TEMA, :V_ITEM_PERSONAL, 0);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 2, :V_COD_TEMA, :V_ITEM_SOLICITANTE, 0);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 3, :V_COD_TEMA, :V_ITEM_TELEFONO, 0);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 4, :V_COD_TEMA, :V_ITEM_PARENTESCO, 1);
  INSERT INTO FORMULARIO_TEMAS_ITEMS_TEMAS (COD_FORMULARIO, ORDEN, COD_TEMA, COD_ITEM_TEMA, REQUERIDO)
  VALUES (:V_COD_FORMULARIO, 5, :V_COD_TEMA, :V_ITEM_FALLECIDO, 0);

  -- 5) Generadores: CRE_TEMAS / CRE_ITEMS_TEMAS solo generan el ID cuando va NULL. Se adelantan al
  --    máximo actual si quedaron atrás (nunca se bajan). GEN_ID con incremento: sin DDL.
  SELECT MAX(T.COD_TEMA) - GEN_ID(GEN_TEMAS, 0) FROM TEMAS T INTO :V_AUX;
  IF (V_AUX > 0) THEN
    V_AUX = GEN_ID(GEN_TEMAS, :V_AUX);
  SELECT MAX(I.COD_ITEM_TEMA) - GEN_ID(GEN_ITEMS_TEMAS, 0) FROM ITEMS_TEMAS I INTO :V_AUX;
  IF (V_AUX > 0) THEN
    V_AUX = GEN_ID(GEN_ITEMS_TEMAS, :V_AUX);
END
^

SET TERM ; ^

-- Verificación (esperado: 15 filas; ORDEN 1-5 tema 'Datos del servicio', 6-15 los 10 temas previos
-- en el mismo orden relativo; COD_VARIABLE no nulo en ORDEN 1, 2, 3 y 5):
-- SELECT FT.ORDEN, T.TEMA, I.ITEM, I.COD_VARIABLE, FT.REQUERIDO
-- FROM FORMULARIO_TEMAS_ITEMS_TEMAS FT
-- INNER JOIN FORMULARIO_TEMA_ITEMS_CONFIG F ON F.COD_FORMULARIO = FT.COD_FORMULARIO
-- INNER JOIN TEMAS T ON T.COD_TEMA = FT.COD_TEMA
-- INNER JOIN ITEMS_TEMAS I ON I.COD_ITEM_TEMA = FT.COD_ITEM_TEMA
-- WHERE F.MACRO = 'CONFSERV'
-- ORDER BY FT.ORDEN;
