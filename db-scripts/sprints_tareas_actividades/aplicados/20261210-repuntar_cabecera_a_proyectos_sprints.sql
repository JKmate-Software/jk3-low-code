-- Change: ba-abm-sprints-proyecto
-- Tasks 1.1-1.3: no existe tool MCP equivalente a `modificar_cabecera_reporte` para formularios.
-- Repuntar el formulario 1111210178 (abm/sprints_tareas_actividades) de SPRINTS_TAREAS_ACTIVIDADES
-- a PROYECTOS_SPRINTS, y renombrar NOMBRE de "Sprint de Proyectos" a "Sprints de Proyecto".
--
-- Se usa el stored procedure del propio sistema PROC_UPD_PROCESO_SISTEMA_JK3 (hace UPDATE sobre
-- PROCESOS_SISTEMAS y, si vienen NOMBRE_TABLA+CLAVE_PRIMARIA+GENERADOR, un UPDATE-OR-INSERT sobre
-- TABLAS_SISTEMAS) en vez de un UPDATE crudo sobre la tabla, para no saltarse la lógica que ese
-- procedure ya mantiene (alta/actualización de TABLAS_SISTEMAS).
--
-- Reenvía TODOS los campos actuales sin cambio (ver SELECT de verificación hecho antes de escribir
-- este script) salvo los 4 que cambian: NOMBRE, NOMBRE_TABLA, GENERADOR, CLAVE_PRIMARIA.
--   - NOMBRE_TABLA: SPRINTS_TAREAS_ACTIVIDADES -> PROYECTOS_SPRINTS
--   - CLAVE_PRIMARIA: "COD_PROYECTO;COD_SPRINT;COD_TAREA;COD_ACTIVIDAD" -> "COD_SPRINT"
--     (PK real de PROYECTOS_SPRINTS, ver extract_ddl de la tabla)
--   - GENERADOR: "" -> "GEN_PROYECTOS_SPRINTS" (generador real usado por el trigger
--     CRE_PROYECTOS_SPRINTS)
--   - NOMBRE: "Sprint de Proyectos" -> "Sprints de Proyecto"

EXECUTE PROCEDURE PROC_UPD_PROCESO_SISTEMA_JK3(
    1111210178,                                    -- COD_PROCESO_SISTEMA
    'abm/sprints_tareas_actividades',               -- PROCESO (sin cambio)
    'Sprints de Proyecto',                          -- NOMBRE (cambia)
    'PROYECTOS_SPRINTS',                            -- NOMBRE_TABLA (cambia)
    'Vm0wd2QyUXlVWGxWV0d4WFlURndVRlpzWkc5V1JteDBaVVYwVjAxV2JETlhhMUpUVmpBeFYySkVUbGhoTVhCUVZtMTRTMk15VGtW', -- DESCRIPCION (sin cambio, tal cual está hoy)
    1,                                               -- MODULO_CENTRAL (sin cambio)
    0,                                               -- MODULO_COMPRAS
    0,                                               -- MODULO_CONTABILIDAD
    0,                                               -- MODULO_FONDOS
    0,                                               -- MODULO_LEGAJOS
    0,                                               -- MODULO_PARQUE
    0,                                               -- MODULO_PERSONAL
    0,                                               -- MODULO_STOCK
    0,                                               -- MODULO_VENTAS
    0,                                               -- MODULO_VISITAS
    0,                                               -- MODULO_FUNERARIA
    0,                                               -- MODULO_SERVICIOS_SOCIALES
    0,                                               -- MODULO_ESTADISTICA
    1,                                               -- COD_PLANTILLA_JK3 (sin cambio)
    NULL,                                            -- COD_USUARIO_CREA (no usado por el UPDATE, solo INSERT)
    NULL,                                            -- COD_DESARROLLADOR (sin cambio, hoy COD_DESARROLLADOR_MODIFICA es NULL)
    NULL,                                            -- MENU (sin cambio)
    NULL,                                            -- SUBMENU (sin cambio)
    NULL,                                            -- GRUPOS (no referenciado por el UPDATE del procedure)
    'GEN_PROYECTOS_SPRINTS',                         -- GENERADOR (cambia)
    'COD_SPRINT',                                    -- CLAVE_PRIMARIA (cambia)
    0,                                               -- COD_PROCESO_SISTEMA_ALIAS (sin cambio)
    '',                                               -- PARAMETROS_ALIAS (sin cambio)
    '',                                               -- DESCRIPCION_ALIAS (sin cambio)
    'Proyectos',                                     -- SUB_CATEGORIA (sin cambio)
    8                                                 -- COD_CAT_PROCESO (sin cambio)
);
