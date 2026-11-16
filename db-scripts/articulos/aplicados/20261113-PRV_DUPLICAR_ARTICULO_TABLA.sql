-- Change: rg-tarea-6804-duplicar-articulo | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Change: rg-tarea-6804-duplicar-articulo | Task: 1.1 | Tarea D-6804
-- SP nuevo (no existe en DESARROLLO al proponer): CREATE OR ALTER no pisa nada existente.
-- Aplicar ANTES de PROC_DUPLICAR_ARTICULOS.sql (que lo llama).
-- Inverso: DROP PROCEDURE PRV_DUPLICAR_ARTICULO_TABLA;  (antes, DROP de PROC_DUPLICAR_ARTICULOS)

SET TERM ^ ;

/*
  Nombre: PRV_DUPLICAR_ARTICULO_TABLA
  Descripcion: Copia las filas de P_TABLA cuyo COD_ARTICULO = P_COD_ORIGEN, con COD_ARTICULO =
               P_COD_NUEVO. Arma la lista de columnas desde RDB$RELATION_FIELDS (sin calculadas) y
               ejecuta un INSERT ... SELECT dinamico con los valores como parametros (sin concatenar).
               - Si P_TABLA no existe en la base: no hace nada y devuelve CANTIDAD = 0.
               - P_CAMPO_CLAVE / P_EXPR_CLAVE: columna de clave propia (PK sin COD_ARTICULO) y
                 expresion SQL fija para su valor nuevo ('NULL' o 'GEN_ID(<gen>, 1)').
               - P_DESCRIPCION: si no es NULL, la columna DESCRIPCION toma este valor.
               - P_CAMPOS_NULOS: columnas separadas por ';' que se insertan en NULL.
  Precondiciones: lo llama solo PROC_DUPLICAR_ARTICULOS, que ya valido los codigos, dentro de su
                  transaccion. P_TABLA, P_CAMPO_CLAVE, P_EXPR_CLAVE y P_CAMPOS_NULOS son literales
                  fijos del llamador, nunca datos del usuario.
  Postcondiciones: CANTIDAD = filas copiadas. Ante cualquier error propaga la excepcion (el llamador
                   deshace todo).
  Ultima modificacion: 2026-11-13 - Tarea D-6804
*/
CREATE OR ALTER PROCEDURE PRV_DUPLICAR_ARTICULO_TABLA (
    P_TABLA VARCHAR(31),
    P_COD_ORIGEN VARCHAR(50),
    P_COD_NUEVO VARCHAR(50),
    P_CAMPO_CLAVE VARCHAR(31),
    P_EXPR_CLAVE VARCHAR(100),
    P_DESCRIPCION VARCHAR(100),
    P_CAMPOS_NULOS VARCHAR(500)
)
RETURNS (
    CANTIDAD INTEGER
)
AS
DECLARE VARIABLE V_TABLA VARCHAR(31);
DECLARE VARIABLE V_CAMPO VARCHAR(31);
DECLARE VARIABLE V_CLAVE VARCHAR(31);
DECLARE VARIABLE V_NULOS VARCHAR(502);
DECLARE VARIABLE V_COLS_INSERT VARCHAR(16000);
DECLARE VARIABLE V_COLS_SELECT VARCHAR(16000);
DECLARE VARIABLE V_SQL VARCHAR(32000);
BEGIN
    CANTIDAD = 0;
    V_TABLA = UPPER(TRIM(:P_TABLA));
    V_CLAVE = UPPER(TRIM(COALESCE(:P_CAMPO_CLAVE, '')));
    V_NULOS = ';' || UPPER(COALESCE(:P_CAMPOS_NULOS, '')) || ';';

    -- Tabla inexistente en esta base (p. ej. PROVEEDORES_ARTICULOS o tablas propias de un cliente)
    IF (NOT EXISTS (SELECT 1
                    FROM RDB$RELATIONS R
                    WHERE R.RDB$RELATION_NAME = :V_TABLA
                      AND R.RDB$VIEW_BLR IS NULL)) THEN
        EXIT;

    EXECUTE STATEMENT ('SELECT COUNT(*) FROM "' || :V_TABLA || '" WHERE "COD_ARTICULO" = :ORIG')
        (ORIG := :P_COD_ORIGEN)
        INTO :CANTIDAD;

    IF (COALESCE(:CANTIDAD, 0) = 0) THEN
    BEGIN
        CANTIDAD = 0;
        EXIT;
    END

    V_COLS_INSERT = '';
    V_COLS_SELECT = '';

    FOR SELECT TRIM(RF.RDB$FIELD_NAME)
        FROM RDB$RELATION_FIELDS RF
        INNER JOIN RDB$FIELDS F ON F.RDB$FIELD_NAME = RF.RDB$FIELD_SOURCE
        WHERE RF.RDB$RELATION_NAME = :V_TABLA
          AND F.RDB$COMPUTED_BLR IS NULL
          AND RF.RDB$FIELD_NAME <> 'COD_ARTICULO'
        ORDER BY RF.RDB$FIELD_POSITION
        INTO :V_CAMPO
    DO
    BEGIN
        V_COLS_INSERT = V_COLS_INSERT || ', "' || V_CAMPO || '"';

        IF (V_CAMPO = V_CLAVE) THEN
            V_COLS_SELECT = V_COLS_SELECT || ', ' || :P_EXPR_CLAVE;
        ELSE IF (:P_DESCRIPCION IS NOT NULL AND V_CAMPO = 'DESCRIPCION') THEN
            V_COLS_SELECT = V_COLS_SELECT || ', CAST(:DESCR AS VARCHAR(100))';
        ELSE IF (POSITION(';' || V_CAMPO || ';' IN V_NULOS) > 0) THEN
            V_COLS_SELECT = V_COLS_SELECT || ', NULL';
        ELSE
            V_COLS_SELECT = V_COLS_SELECT || ', "' || V_CAMPO || '"';
    END

    V_SQL = 'INSERT INTO "' || V_TABLA || '" ("COD_ARTICULO"' || V_COLS_INSERT || ')'
         || ' SELECT CAST(:NUEVO AS VARCHAR(50))' || V_COLS_SELECT
         || ' FROM "' || V_TABLA || '" WHERE "COD_ARTICULO" = :ORIG';

    -- Dos variantes: Firebird 3 rechaza parametros con nombre que no se usan en el texto
    IF (:P_DESCRIPCION IS NULL) THEN
        EXECUTE STATEMENT (V_SQL)
            (NUEVO := :P_COD_NUEVO, ORIG := :P_COD_ORIGEN);
    ELSE
        EXECUTE STATEMENT (V_SQL)
            (NUEVO := :P_COD_NUEVO, ORIG := :P_COD_ORIGEN, DESCR := :P_DESCRIPCION);
END^

SET TERM ; ^
