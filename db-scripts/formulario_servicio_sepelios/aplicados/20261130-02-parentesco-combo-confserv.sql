-- Change: fl-encuesta-conformidad-datos-servicio | Task: 6.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: fl-encuesta-conformidad-datos-servicio | Tarea JKmate #7010 | Task: 6.1
-- Reemplaza, en el tema "Datos del servicio" de la plantilla CONFSERV, el ítem de texto libre
-- 'Parentesco' (102 en DESARROLLO, compartido con otras 3 plantillas, no se modifica) por un combo:
-- ítem nuevo 'Parentesco con el fallecido', TIPO 'Menu', con las opciones del dominio PARENTESCO_FAM.
--
-- Solo para DESARROLLO, donde ya está aplicado el script 01 con el 102 en ORDEN 4. En FUTURO no se
-- corre: el Bloque 3 de docs/migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql
-- deja directamente el estado final.
--
-- Tipo: datos de catálogo + UPDATE de una fila existente + DELETE de respuestas de prueba (destructivo:
-- respaldo previo en rollback/02-parentesco-combo-confserv-rollback.sql).
--
-- Pasos:
--   1) Crea el ítem 'Parentesco con el fallecido' (o lo reusa si ya existe por texto; ITEM es UNIQUE).
--      DATASET = SELECT * FROM PROC_GET_DOMINIO('PARENTESCO_FAM'); clave COD_DOMINIO, texto CADENA.
--      El motor lo usa como SELECT A.COD_DOMINIO, A.CADENA FROM (<DATASET>) A.
--   2) Borra las respuestas del ítem 102 en CONFSERV (en DESARROLLO, solo la de prueba del 2026-11-30,
--      'HIJO' en la encuesta 120 del servicio 01996): primero el enlace en SERVICIOS_SEPELIOS_HIST_FORM
--      y después la fila de HIST_FORM_TEMAS_ITEMS_TEMAS.
--   3) Cambia el COD_ITEM_TEMA de la fila del tema 'Datos del servicio' que tiene el 102 (ORDEN 4) por
--      el ítem nuevo. ORDEN y REQUERIDO (1) no cambian.
--   4) Adelanta GEN_ITEMS_TEMAS si quedó atrás.
-- Idempotente: si la plantilla ya no tiene el 102 en ese tema, los pasos 2 y 3 no hacen nada.
--
-- Revertir (con el respaldo de rollback/, en este orden):
--   UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS SET COD_ITEM_TEMA = 102
--    WHERE COD_FORMULARIO = <plantilla CONFSERV> AND ORDEN = 4;
--   DELETE FROM ITEMS_TEMAS WHERE ITEM = 'Parentesco con el fallecido';  -- solo si nadie más lo usa
--   Reinsertar la respuesta de prueba desde el respaldo (opcional).

SET TERM ^ ;

EXECUTE BLOCK
AS
  DECLARE VARIABLE V_COD_FORMULARIO INTEGER;
  DECLARE VARIABLE V_COD_TEMA INTEGER;
  DECLARE VARIABLE V_ITEM_VIEJO INTEGER;
  DECLARE VARIABLE V_ITEM_NUEVO INTEGER;
  DECLARE VARIABLE V_AUX BIGINT;
BEGIN
  SELECT FIRST 1 F.COD_FORMULARIO
  FROM FORMULARIO_TEMA_ITEMS_CONFIG F
  WHERE F.MACRO = 'CONFSERV'
  ORDER BY F.COD_FORMULARIO
  INTO :V_COD_FORMULARIO;

  IF (V_COD_FORMULARIO IS NULL) THEN
    EXIT; -- base sin la encuesta de conformidad

  SELECT T.COD_TEMA FROM TEMAS T WHERE T.TEMA = 'Datos del servicio' INTO :V_COD_TEMA;
  IF (V_COD_TEMA IS NULL) THEN
    EXIT; -- falta el script 01

  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Parentesco' INTO :V_ITEM_VIEJO;

  -- 1) Ítem combo (reusa si ya existe por texto)
  SELECT I.COD_ITEM_TEMA FROM ITEMS_TEMAS I WHERE I.ITEM = 'Parentesco con el fallecido' INTO :V_ITEM_NUEVO;
  IF (V_ITEM_NUEVO IS NULL) THEN
  BEGIN
    SELECT COALESCE(MAX(I.COD_ITEM_TEMA), 0) + 1 FROM ITEMS_TEMAS I INTO :V_ITEM_NUEVO;
    INSERT INTO ITEMS_TEMAS (COD_ITEM_TEMA, DESCRIPCION, TIPO, ITEM, DATASET, CAMPO_CLAVE_DATASET,
                             CAMPO_DESC_DATASET)
    VALUES (:V_ITEM_NUEVO, 'Parentesco con el fallecido', 'Menu', 'Parentesco con el fallecido',
            'SELECT * FROM PROC_GET_DOMINIO(''PARENTESCO_FAM'')', 'COD_DOMINIO', 'CADENA');
  END

  IF (V_ITEM_VIEJO IS NOT NULL AND
      EXISTS(SELECT 1 FROM FORMULARIO_TEMAS_ITEMS_TEMAS FT
             WHERE FT.COD_FORMULARIO = :V_COD_FORMULARIO
               AND FT.COD_TEMA = :V_COD_TEMA
               AND FT.COD_ITEM_TEMA = :V_ITEM_VIEJO)) THEN
  BEGIN
    -- 2) Respuestas del ítem viejo en este tema de CONFSERV (en DESARROLLO, solo la de prueba)
    DELETE FROM SERVICIOS_SEPELIOS_HIST_FORM S
    WHERE S.COD_HIST_FORMULARIO_TEMA_ITEM IN (
      SELECT H.COD_HIST_FORMULARIO_TEMA_ITEM FROM HIST_FORM_TEMAS_ITEMS_TEMAS H
      WHERE H.COD_FORMULARIO = :V_COD_FORMULARIO
        AND H.COD_TEMA = :V_COD_TEMA
        AND H.COD_ITEM_TEMA = :V_ITEM_VIEJO);

    DELETE FROM HIST_FORM_TEMAS_ITEMS_TEMAS H
    WHERE H.COD_FORMULARIO = :V_COD_FORMULARIO
      AND H.COD_TEMA = :V_COD_TEMA
      AND H.COD_ITEM_TEMA = :V_ITEM_VIEJO;

    -- 3) Reemplazo en la plantilla (mismo ORDEN y REQUERIDO)
    UPDATE FORMULARIO_TEMAS_ITEMS_TEMAS FT
    SET FT.COD_ITEM_TEMA = :V_ITEM_NUEVO
    WHERE FT.COD_FORMULARIO = :V_COD_FORMULARIO
      AND FT.COD_TEMA = :V_COD_TEMA
      AND FT.COD_ITEM_TEMA = :V_ITEM_VIEJO;
  END

  -- 4) Generador: CRE_ITEMS_TEMAS solo genera el ID cuando va NULL. Se adelanta si quedó atrás.
  SELECT MAX(I.COD_ITEM_TEMA) - GEN_ID(GEN_ITEMS_TEMAS, 0) FROM ITEMS_TEMAS I INTO :V_AUX;
  IF (V_AUX > 0) THEN
    V_AUX = GEN_ID(GEN_ITEMS_TEMAS, :V_AUX);
END
^

SET TERM ; ^

-- Verificación (esperado: 15 filas; ORDEN 4 = 'Parentesco con el fallecido', TIPO 'Menu',
-- COD_DOMINIO / CADENA, REQUERIDO 1; ninguna fila con el ítem 'Parentesco'):
-- SELECT FT.ORDEN, T.TEMA, I.ITEM, I.TIPO, I.CAMPO_CLAVE_DATASET, I.CAMPO_DESC_DATASET, FT.REQUERIDO
-- FROM FORMULARIO_TEMAS_ITEMS_TEMAS FT
-- INNER JOIN FORMULARIO_TEMA_ITEMS_CONFIG F ON F.COD_FORMULARIO = FT.COD_FORMULARIO
-- INNER JOIN TEMAS T ON T.COD_TEMA = FT.COD_TEMA
-- INNER JOIN ITEMS_TEMAS I ON I.COD_ITEM_TEMA = FT.COD_ITEM_TEMA
-- WHERE F.MACRO = 'CONFSERV'
-- ORDER BY FT.ORDEN;
--
-- Opciones del combo (esperado: las del dominio PARENTESCO_FAM):
-- SELECT * FROM PROC_GET_LIST_VAL_ITEM_TEMA(
--   (SELECT COD_ITEM_TEMA FROM ITEMS_TEMAS WHERE ITEM = 'Parentesco con el fallecido'));
