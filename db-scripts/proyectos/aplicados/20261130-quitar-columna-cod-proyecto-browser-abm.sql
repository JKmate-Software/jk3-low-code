-- Revierte parcialmente agregar-columnas-browser-abm-proyectos.sql: el desarrollador confirmó que
-- la grilla de selección del ABM (#resultados-brw-abm) solo necesitaba agregar NOMBRE_PROYECTO,
-- no COD_PROYECTO. Via el procedure oficial PROC_DEL_CAMPO_BROWSER_TABLA (inserta una nueva
-- versión con ACTIVO=0 para esa columna, mismo patrón versionado que el resto de esta tabla --
-- no borra la fila anterior).
-- COD_USUARIO_BORRA = 34 (BAUTISTAR / Bautista Rodriguez).

EXECUTE PROCEDURE PROC_DEL_CAMPO_BROWSER_TABLA(
    'PROYECTOS', 'COD_PROYECTO', NULL, 34
);
