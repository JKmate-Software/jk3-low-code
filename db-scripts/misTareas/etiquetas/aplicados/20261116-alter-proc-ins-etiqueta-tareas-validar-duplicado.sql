CREATE OR ALTER PROCEDURE PROC_INS_ETIQUETA_TAREAS (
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

    -- ba-validar-etiqueta-duplicada-mistareas: rechazo global por nombre (sin filtrar por
    -- COD_USUARIO), ya que el catálogo de etiquetas es compartido entre todos los usuarios.
    IF (EXISTS (
        SELECT 1 FROM ETIQUETAS_TAREAS
        WHERE UPPER(TRIM(NOMBRE)) = UPPER(TRIM(:P_NOMBRE))
    )) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Ya existe una etiqueta con ese nombre.';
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
