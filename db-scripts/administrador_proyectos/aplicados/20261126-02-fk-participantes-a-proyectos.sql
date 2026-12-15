-- Change: fl-admin-proyectos-correcciones-base | Task: 3.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-26
-- Change: fl-admin-proyectos-correcciones-base
-- Las FK de COD_PROYECTO de las tablas de participantes apuntaban a PROCESOS_PROYECTOS.
-- Se reemplazan por FK a PROYECTOS. Verificado antes: 0 filas huerfanas contra PROYECTOS.
-- Rollback: rollback/02-fk-participantes-a-proyectos-rollback.sql
-- Ejecutar en orden, una sentencia por vez.

ALTER TABLE PROYECTOS_TAREAS_ACTIVI_USUAR DROP CONSTRAINT FK_COD_PROCESO_PROYEC_USU;

ALTER TABLE PROYECTOS_TAREAS_ACTIVI_USUAR ADD CONSTRAINT FK_PTAU_PROYECTOS
  FOREIGN KEY (COD_PROYECTO) REFERENCES PROYECTOS (COD_PROYECTO);

ALTER TABLE SPRINTS_TAREAS_ACTIVI_USUARIOS DROP CONSTRAINT FK_COD_PROCESO_PROYECTO_USU;

ALTER TABLE SPRINTS_TAREAS_ACTIVI_USUARIOS ADD CONSTRAINT FK_STAU_PROYECTOS
  FOREIGN KEY (COD_PROYECTO) REFERENCES PROYECTOS (COD_PROYECTO);
