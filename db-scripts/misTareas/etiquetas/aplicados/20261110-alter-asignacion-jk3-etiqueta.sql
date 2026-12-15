/* Tarea JKmate #6752 -- misTareas: asignar etiqueta personal (1 sola) a una tarea
   openspec/changes/ba-etiquetas-personales-tareas

   Modela la asociacion 0 o 1 etiqueta personal por tarea (ver design.md - Modelo de datos:
   columna FK simple en ASIGNACION_JK3). ON DELETE SET NULL: si se borra una etiqueta personal
   (PROC_DEL_ETIQUETA_PERSONAL) que ya estaba asociada a alguna tarea, la tarea queda sin etiqueta
   en vez de bloquear el borrado por integridad referencial. */

ALTER TABLE ASIGNACION_JK3 ADD COD_ETIQUETAS_PERSONALES INTEGER;

ALTER TABLE ASIGNACION_JK3 ADD CONSTRAINT FK_ASIGNACION_JK3_ETIQUETA
    FOREIGN KEY (COD_ETIQUETAS_PERSONALES) REFERENCES ETIQUETAS_PERSONALES (COD_ETIQUETAS_PERSONALES)
    ON DELETE SET NULL ON UPDATE NO ACTION;

COMMIT;
