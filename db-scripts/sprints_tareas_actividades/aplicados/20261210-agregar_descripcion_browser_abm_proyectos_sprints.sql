-- Change: ba-mostrar-nombre-browser-abm
-- Habilita DESCRIPCION como campo visible/buscable del browser de búsqueda genérico ABM
-- (framework api/cABMForm.js) para el proceso abm/sprints_tareas_actividades, cuya tabla
-- real es PROYECTOS_SPRINTS (PROCESOS_SISTEMAS.NOMBRE_TABLA). Hoy esa tabla no tiene ninguna
-- fila en TABLAS_SISTEMAS_BROW_ABM, por eso el browser solo muestra NRO_REGISTRO.
-- Análogo a la fila ya existente para PROCESOS_PROYECTOS / NOMBRE (COD_TABLAS_SISTEMAS_BROW_ABM 15363).
-- COD_TABLAS_SISTEMAS_BROW_ABM, FECHA_HORA_MODIFICACION y COD_MODIFICACION se completan solos
-- (triggers CRE_TABLAS_SISTEMAS_BROW_ABM / TR_TABLAS_SISTEMAS_BROW_ABM).

INSERT INTO TABLAS_SISTEMAS_BROW_ABM
  (NOMBRE_TABLA, CAMPO_TABLA, NOMBRE_ETIQUETA, ES_BUSQUEDA, ACTIVO)
VALUES
  ('PROYECTOS_SPRINTS', 'DESCRIPCION', 'Descripcion', 1, 1);
