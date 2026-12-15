-- Registra PROYECTOS como tabla asociada del formulario abm/proyectos
-- (COD_PROCESO_SISTEMA 170771188), hoy en NULL porque el formulario se creo
-- como stub "en blanco" (sin generarAbm) y no existe ninguna tool MCP que
-- permita setear NOMBRE_TABLA sobre un formulario ya existente.
-- Necesario para que los controles de cabecera (crear_control con CAMPO)
-- se interpreten contra PROYECTOS. Las grillas PROYECTOS_MODULOS/
-- PROYECTOS_VERTICALES NO necesitan este registro: cada DATAGRID bindea su
-- propia tabla via la propiedad de control TABLA_ASOCIADA.

INSERT INTO TABLAS_SISTEMAS (
    NOMBRE_TABLA,
    NOMBRE,
    CON_NIVEL_ACCESO,
    GENERADOR,
    CLAVE_PRIMARIA,
    ES_REFERENCIA_VISITABLE,
    PRIORIDAD_SINCRONIZACION,
    CAMPO_DESCRIPCION
)
VALUES (
    'PROYECTOS',
    'PROYECTOS',
    0,
    'GEN_PROYECTOS',
    'COD_PROYECTO',
    0,
    'Servidor',
    'NOMBRE_PROYECTO'
);

INSERT INTO TABLAS_PROCESOS_SISTEMAS (
    COD_PROCESO_SISTEMA,
    NOMBRE_TABLA
)
VALUES (
    170771188,
    'PROYECTOS'
);

UPDATE PROCESOS_SISTEMAS
SET NOMBRE_TABLA = 'PROYECTOS'
WHERE COD_PROCESO_SISTEMA = 170771188;
