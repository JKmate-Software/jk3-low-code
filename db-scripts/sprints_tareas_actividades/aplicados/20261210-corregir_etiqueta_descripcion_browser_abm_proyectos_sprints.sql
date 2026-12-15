-- Change: ba-mostrar-nombre-browser-abm
-- Corrige la etiqueta de la fila ya aplicada en TABLAS_SISTEMAS_BROW_ABM
-- (20261210-agregar_descripcion_browser_abm_proyectos_sprints.sql, COD_TABLAS_SISTEMAS_BROW_ABM
-- 15366): el campo CAMPO_TABLA sigue siendo DESCRIPCION (única columna descriptiva real de
-- PROYECTOS_SPRINTS), pero el formulario abm/sprints_tareas_actividades ya le dice "Nombre" a
-- ese campo (ver form.json, control CONTROL_FORM_11112629, TITULO="Nombre") -- se corrige la
-- etiqueta para que el browser de búsqueda use la misma terminología que el resto del formulario.

UPDATE TABLAS_SISTEMAS_BROW_ABM
SET NOMBRE_ETIQUETA = 'Nombre'
WHERE COD_TABLAS_SISTEMAS_BROW_ABM = 15366;
