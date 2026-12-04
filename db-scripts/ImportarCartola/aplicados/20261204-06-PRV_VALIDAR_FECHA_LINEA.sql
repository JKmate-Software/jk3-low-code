-- Change: dreg-importar-cartola-lineas-al-pie | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-04
-- 06 - PRV_VALIDAR_FECHA_LINEA (nuevo, privado). Solo lectura. Base destino: DESARROLLO.
-- Lo usa PRV_LEER_LINEAS_CARTOLA (07). Crear antes que 07.
-- Inverso: DROP PROCEDURE PRV_VALIDAR_FECHA_LINEA; (después de restaurar el lector desde rollback/)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_VALIDAR_FECHA_LINEA (
    P_LINEA BLOB SUB_TYPE TEXT,
    P_CARACTER_SEPARADOR VARCHAR(1),
    P_DELIMITADOR_CADENA VARCHAR(5),
    P_NUMERO_COLUMNA INTEGER,
    P_SEPARADOR_FECHA VARCHAR(1)
)
RETURNS (
    CELDA VARCHAR(100),
    FECHA_TEXTO VARCHAR(10),
    VALIDA SMALLINT
)
AS
/*
  Nombre: PRV_VALIDAR_FECHA_LINEA
  Descripción: Dice si la celda de fecha de una línea de cartola tiene forma de fecha, sin convertirla.
    P_LINEA es la línea ya recortada (caracteres a excluir aplicados); P_NUMERO_COLUMNA es la columna
    de la fila FECHA del formato (1 = primera). Se usa el texto anterior al primer espacio (una fecha
    con hora "02/11/2026 00:00:00" vale como la fecha). Es válida si, sin el separador de fecha, son
    solo dígitos (4 a 8) y hay exactamente dos separadores, con un total de hasta 10 caracteres; sin
    separador en el formato, 6 a 8 dígitos. CELDA devuelve el texto de la celda (hasta 100
    caracteres; vacío si no hay celda) y FECHA_TEXTO la fecha reconocida (vacío si no es válida). Es
    un filtro previo: una fecha imposible (31/02) la rechaza después PROC_FECHA_STR_TO_DATE.
  Precondiciones: ninguna; con P_NUMERO_COLUMNA nulo devuelve VALIDA = 0.
  Postcondiciones: no modifica datos ni lanza excepciones por el contenido de la celda.
  Última modificación: 2026-11-26 dreg - change dreg-importar-cartola-lineas-al-pie: creación.
*/
DECLARE VARIABLE V_PARTE VARCHAR(500);
DECLARE VARIABLE V_IDX INTEGER;
DECLARE VARIABLE V_TOKEN VARCHAR(500);
DECLARE VARIABLE V_SOLO VARCHAR(500);
DECLARE VARIABLE V_SEP VARCHAR(1);
DECLARE VARIABLE V_POS INTEGER;
BEGIN
  CELDA = '';
  FECHA_TEXTO = '';
  VALIDA = 0;
  V_SEP = COALESCE(:P_SEPARADOR_FECHA, '');
  V_IDX = 1;

  BUSCAR:
  FOR
    SELECT LEFT(PART, 500)
    FROM SPLIT_STRING_DELIMITADOR(:P_LINEA, :P_CARACTER_SEPARADOR, :P_DELIMITADOR_CADENA)
    INTO :V_PARTE
  DO
  BEGIN
    IF (:V_IDX = :P_NUMERO_COLUMNA) THEN
    BEGIN
      SELECT TRIM(P.TEXTO_LIMPIO)
      FROM PROC_LIMPIAR_CARACTERES_CONTROL(:V_PARTE) P
      INTO :V_TOKEN;
      CELDA = LEFT(:V_TOKEN, 100);

      V_POS = POSITION(' ' IN :V_TOKEN);
      IF (:V_POS > 1) THEN
        V_TOKEN = LEFT(:V_TOKEN, :V_POS - 1);

      IF (:V_TOKEN <> '' AND CHAR_LENGTH(:V_TOKEN) <= 10) THEN
      BEGIN
        IF (:V_SEP = '') THEN
          V_SOLO = :V_TOKEN;
        ELSE
          V_SOLO = REPLACE(:V_TOKEN, :V_SEP, '');

        IF (:V_SOLO SIMILAR TO '[0-9]+') THEN
        BEGIN
          IF (:V_SEP = '') THEN
          BEGIN
            IF (CHAR_LENGTH(:V_SOLO) BETWEEN 6 AND 8) THEN
              VALIDA = 1;
          END
          ELSE
          BEGIN
            IF (CHAR_LENGTH(:V_TOKEN) - CHAR_LENGTH(:V_SOLO) = 2
              AND CHAR_LENGTH(:V_SOLO) BETWEEN 4 AND 8) THEN
              VALIDA = 1;
          END
        END

        IF (:VALIDA = 1) THEN
          FECHA_TEXTO = :V_TOKEN;
      END

      LEAVE BUSCAR;
    END

    V_IDX = :V_IDX + 1;
  END

  SUSPEND;
END^

SET TERM ; ^
