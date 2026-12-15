-- ba-etiquetas-mistareas-catalogo-global
-- Paso 4 de la migración (Decisión 3/5/6 de design.md): procedures del catálogo recreado,
-- sin "PERSONAL(ES)" en el nombre y sin filtro por COD_USUARIO (catálogo GLOBAL).
-- Requiere que 01 ya esté aplicado (ETIQUETAS_TAREAS/GEN_ETIQUETAS_TAREAS existentes).

-- P_COD_USUARIO se mantiene en la firma de los 3 objetos (Decisión 6: compatibilidad del
-- contrato de parámetros, el JS cliente sigue enviando codUsuario sin cambios) pero ya no se
-- usa en la lógica de ninguno de los 3.

SET TERM ^ ;

CREATE PROCEDURE PROC_LIST_ETIQUETAS_TAREAS (
    P_COD_USUARIO INTEGER
)
RETURNS (
    COD_ETIQUETAS_PERSONALES INTEGER,
    NOMBRE VARCHAR(100),
    COLOR VARCHAR(20),
    FECHA_ALTA TIMESTAMP
)
AS
BEGIN
    -- P_COD_USUARIO ya no se usa: el catálogo es global, no se filtra por usuario (Decisión 6).
    FOR
        SELECT
            ET.COD_ETIQUETAS_PERSONALES,
            ET.NOMBRE,
            ET.COLOR,
            ET.FECHA_ALTA
        FROM ETIQUETAS_TAREAS ET
        ORDER BY ET.FECHA_ALTA DESC
        INTO :COD_ETIQUETAS_PERSONALES, :NOMBRE, :COLOR, :FECHA_ALTA
    DO
        SUSPEND;
END
^

CREATE PROCEDURE PROC_INS_ETIQUETA_TAREAS (
    P_COD_USUARIO INTEGER,
    P_NOMBRE VARCHAR(100),
    P_COLOR VARCHAR(20)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_ETIQUETAS_PERSONALES INTEGER
)
AS
BEGIN
    -- P_COD_USUARIO ya no se usa: el catálogo es global, no se asocia dueño (Decisión 6).
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    COD_ETIQUETAS_PERSONALES = NULL;

    IF (P_NOMBRE IS NULL OR TRIM(P_NOMBRE) = '') THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El nombre de la etiqueta es obligatorio.';
        SUSPEND;
        EXIT;
    END

    COD_ETIQUETAS_PERSONALES = GEN_ID(GEN_ETIQUETAS_TAREAS, 1);

    INSERT INTO ETIQUETAS_TAREAS (
        COD_ETIQUETAS_PERSONALES, NOMBRE, COLOR, FECHA_ALTA
    ) VALUES (
        :COD_ETIQUETAS_PERSONALES, :P_NOMBRE, :P_COLOR, CURRENT_TIMESTAMP
    );

    SUSPEND;
END
^

CREATE PROCEDURE PROC_DEL_ETIQUETA_TAREAS (
    P_COD_USUARIO INTEGER,
    P_COD_ETIQUETAS_PERSONALES INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
    -- P_COD_USUARIO ya no se usa: el catálogo es global, ya no hay validación de dueño (Decisión 6).
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;

    IF (NOT EXISTS (
        SELECT 1 FROM ETIQUETAS_TAREAS ET
        WHERE ET.COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETAS_PERSONALES
    )) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'La etiqueta indicada no existe.';
        SUSPEND;
        EXIT;
    END

    IF (EXISTS (
        SELECT 1 FROM ASIGNACION_ETIQUETAS_TAREA TE
        WHERE TE.COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETAS_PERSONALES
    )) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'No se puede eliminar una etiqueta con tareas asociadas.';
        SUSPEND;
        EXIT;
    END

    DELETE FROM ETIQUETAS_TAREAS
    WHERE COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETAS_PERSONALES;

    SUSPEND;
END
^

SET TERM ; ^
