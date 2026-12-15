-- ba-etiquetas-mistareas-catalogo-global
-- Paso 3 de la migración (Decisión 4 de design.md):
--   a) Migrar la relación tarea-etiqueta existente (ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES)
--      hacia la tabla puente ASIGNACION_ETIQUETAS_TAREA.
--   b) Renombrar etiquetas duplicadas por NOMBRE entre usuarios distintos (se mantienen TODAS las
--      filas, nunca se fusionan): para cada NOMBRE repetido en ETIQUETAS_TAREAS, se ordena por
--      COD_ETIQUETAS_PERSONALES (orden de alta/aparición) y se renombra la 2da, 3ra, etc. ocurrencia
--      con sufijo " (2)", " (3)", etc.
-- Requiere que 01 y 02 ya estén aplicados.

-- a) Migración de la relación tarea-etiqueta existente
INSERT INTO ASIGNACION_ETIQUETAS_TAREA (COD_ASIGNACION_JK3, COD_ETIQUETAS_PERSONALES, FECHA_ALTA)
SELECT A.COD_ASIGNACION_JK3, A.COD_ETIQUETAS_PERSONALES, CURRENT_TIMESTAMP
FROM ASIGNACION_JK3 A
WHERE A.COD_ETIQUETAS_PERSONALES IS NOT NULL;

-- b) Renombrado de duplicados por NOMBRE (mantiene todas las filas, nunca fusiona)
EXECUTE BLOCK
AS
DECLARE VARIABLE V_NOMBRE VARCHAR(100);
DECLARE VARIABLE V_COD INTEGER;
DECLARE VARIABLE V_ORDEN INTEGER;
DECLARE VARIABLE V_NOMBRE_ANTERIOR VARCHAR(100);
BEGIN
    V_NOMBRE_ANTERIOR = NULL;
    V_ORDEN = 0;

    FOR
        SELECT ET.NOMBRE, ET.COD_ETIQUETAS_PERSONALES
        FROM ETIQUETAS_TAREAS ET
        WHERE ET.NOMBRE IN (
            SELECT ET2.NOMBRE
            FROM ETIQUETAS_TAREAS ET2
            GROUP BY ET2.NOMBRE
            HAVING COUNT(*) > 1
        )
        ORDER BY ET.NOMBRE, ET.COD_ETIQUETAS_PERSONALES ASC
        INTO :V_NOMBRE, :V_COD
    DO
    BEGIN
        IF (V_NOMBRE_ANTERIOR IS NULL OR V_NOMBRE_ANTERIOR <> :V_NOMBRE) THEN
        BEGIN
            V_ORDEN = 1;
            V_NOMBRE_ANTERIOR = :V_NOMBRE;
        END
        ELSE
            V_ORDEN = V_ORDEN + 1;

        IF (V_ORDEN > 1) THEN
            UPDATE ETIQUETAS_TAREAS
            SET NOMBRE = :V_NOMBRE || ' (' || :V_ORDEN || ')'
            WHERE COD_ETIQUETAS_PERSONALES = :V_COD;
    END
END
