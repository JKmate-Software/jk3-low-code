-- Change: ba-areas-proyectos-abm-funcional
-- Motivo: AREAS_PROYECTOS no tiene registro en TABLAS_SISTEMAS (a diferencia de
-- ACTIVIDADES_MODELOS, que sí lo tiene), por lo que el motor generico de ABM de JK3
-- no sabe cual es la clave primaria ni el generador de la tabla y no arma el grid de
-- listado/busqueda ni el alta/guardado en abm/areas_proyectos. Sin este registro el
-- formulario solo muestra el input NOMBRE_AREA suelto, sin grid, sin boton "+ Crear"
-- y sin forma de guardar.
--
-- Valores tomados de la estructura real de AREAS_PROYECTOS: PK COD_AREA (autogenerada
-- por el trigger ya existente CRE_AREAS_PROYECTOS via GEN_AREAS_PROYECTOS).

INSERT INTO TABLAS_SISTEMAS (
    NOMBRE_TABLA, NOMBRE, CON_NIVEL_ACCESO, GENERADOR, CLAVE_PRIMARIA,
    ES_REFERENCIA_VISITABLE, PRIORIDAD_SINCRONIZACION, CAMPO_DESCRIPCION
) VALUES (
    'AREAS_PROYECTOS', 'AREAS_PROYECTOS', 0, 'GEN_AREAS_PROYECTOS', 'COD_AREA',
    0, 'Servidor', 'NOMBRE_AREA'
);
