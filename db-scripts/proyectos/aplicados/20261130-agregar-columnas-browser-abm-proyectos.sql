-- Agrega las columnas que muestra la grilla nativa de seleccion de registros del ABM
-- (#resultados-brw-abm) para la tabla PROYECTOS: hoy no hay ninguna fila en
-- TABLAS_SISTEMAS_BROW_ABM para esta tabla, asi que esa grilla no sabe que mostrar
-- aparte del campo generico. Via el procedure oficial PROC_SET_CAMPO_BROWSER_TABLA
-- (hace un INSERT internamente -- por eso va como script a confirmar, no directo).
-- COD_USUARIO_MODIFICA = 34 (BAUTISTAR / Bautista Rodriguez, COD_DESARROLLADOR 170421).

EXECUTE PROCEDURE PROC_SET_CAMPO_BROWSER_TABLA(
    'PROYECTOS', 'COD_PROYECTO', 'Código', NULL, NULL, NULL, 1, 'CONTAINING', 1, NULL, 34
);

EXECUTE PROCEDURE PROC_SET_CAMPO_BROWSER_TABLA(
    'PROYECTOS', 'NOMBRE_PROYECTO', 'Nombre', NULL, NULL, NULL, 1, 'CONTAINING', 1, NULL, 34
);
