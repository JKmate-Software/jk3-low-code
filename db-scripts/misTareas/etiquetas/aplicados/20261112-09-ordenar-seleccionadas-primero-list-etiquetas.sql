-- ba-etiquetas-mistareas-catalogo-global
-- Detectado al usar el picker multi-select en la instancia real: al reabrir la grilla de
-- selección (editar tarea, o reabrir el filtro) las etiquetas ya elegidas no se ven marcadas si
-- quedan fuera de la vista inicial (la grilla no pagina, pero sí hay buscador/scroll). El
-- desarrollador pidió que el orden "seleccionadas primero" se resuelva en el proc (no ordenando en
-- JS): se agrega P_COD_ETIQUETAS_SELECCIONADAS (CSV de códigos, mismo patrón ya usado en
-- GET_ASIGNACION_DESARROLLADORES.IN_COD_ETIQUETAS), usado SOLO para ORDER BY, nunca para filtrar.
-- Sirve tanto para el picker de la tarea (selección actual del picker, no necesariamente la
-- persistida) como para el filtro del panel (selección actual del filtro).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_ETIQUETAS_TAREAS (
    P_COD_USUARIO INTEGER,
    P_COD_ETIQUETAS_SELECCIONADAS VARCHAR(500)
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
        ORDER BY
            CASE
                WHEN :P_COD_ETIQUETAS_SELECCIONADAS IS NOT NULL
                 AND (',' || :P_COD_ETIQUETAS_SELECCIONADAS || ',') LIKE ('%,' || CAST(ET.COD_ETIQUETAS_PERSONALES AS VARCHAR(20)) || ',%')
                THEN 0
                ELSE 1
            END,
            ET.FECHA_ALTA DESC
        INTO :COD_ETIQUETAS_PERSONALES, :NOMBRE, :COLOR, :FECHA_ALTA
    DO
        SUSPEND;
END
^

SET TERM ; ^
