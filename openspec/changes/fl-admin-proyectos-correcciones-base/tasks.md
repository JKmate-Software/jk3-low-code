# Tasks

## 1. Respaldo previo (rollback)

- [x] 1.1 Extraer con `firebird-desarrollo` (`RDB$PROCEDURES` / `RDB$PROCEDURE_PARAMETERS`) el DDL actual de `PROC_AM_SPRINTS_TAREAS_ACTIV`, `PROC_GET_TAREAS_ACTIV_DEPEND` y `PROC_GET_SPRINT_PARA_PRJ` a `db-scripts/administrador_proyectos/rollback/01-...`, `03-...` y `04-...-rollback.sql`, como `CREATE OR ALTER` ejecutable. Verificar que cada archivo existe y que el cuerpo coincide con el de la base.
- [x] 1.2 Escribir `db-scripts/administrador_proyectos/rollback/02-fk-participantes-a-proyectos-rollback.sql`: `DROP` de `FK_PTAU_PROYECTOS` y `FK_STAU_PROYECTOS` y `ADD` de `FK_COD_PROCESO_PROYEC_USU` y `FK_COD_PROCESO_PROYECTO_USU` hacia `PROCESOS_PROYECTOS (COD_PROCESO_PROYECTO)`. Verificar contra la consulta de `RDB$REF_CONSTRAINTS` hecha en la propuesta.

## 2. Programación en sprints

- [x] 2.1 Aplicar `db-scripts/administrador_proyectos/pendientes/01-fix-proc-am-sprints-tareas-activ.sql`. Verificar con los datos de prueba del proyecto 1:
  - Un alta nueva en el sprint 3 con todos los datos los guarda tal cual, con `RESULTADO` 1.
  - Una modificación con `FECHA_FIN` distinta de `FECHA_INICIO` la conserva.
  - Un sprint inexistente o de otro proyecto, una clave NULL y una fecha de fin anterior a la de inicio devuelven `RESULTADO` 0 con `MENSAJE_ERROR`, sin escribir.
  - Los registros de prueba se dejan como estaban.
- [x] 2.2 Aplicar `pendientes/04-fix-proc-get-sprint-para-prj.sql`. Verificar que `PROC_GET_SPRINT_PARA_PRJ(1, <tarea>, <actividad>)` devuelve solo sprints del proyecto 1, sin los ya programados para ese par y ordenados por `FECHA_INICIO`.

## 3. Estructura de tareas del proyecto

- [x] 3.1 Aplicar `pendientes/02-fk-participantes-a-proyectos.sql`, una sentencia por vez. Verificar en `RDB$REF_CONSTRAINTS` que `FK_PTAU_PROYECTOS` y `FK_STAU_PROYECTOS` apuntan a `PROYECTOS` y que las FK viejas ya no existen.
- [x] 3.2 Aplicar `pendientes/03-fix-proc-get-tareas-activ-depend.sql`. Verificar que `PROC_GET_TAREAS_ACTIV_DEPEND(1, <Cierre de caja>, 4)`:
  - no devuelve "Cierre de caja"/Capacitación, que ya es dependencia;
  - no devuelve "Cierre de caja"/Validación, que es el propio par;
  - solo devuelve pares de `PROYECTOS_TAREAS_ACTIVIDADES` del proyecto 1.
- [x] 3.3 Aplicar `pendientes/05-ajustar-gen-proyectos.sql`. Verificar que `GEN_ID(GEN_PROYECTOS, 0)` es 1.

## 4. Integración y documentación

- [x] 4.1 Mover los scripts aplicados a `db-scripts/administrador_proyectos/aplicados/20261126-<nombre>.sql`, con encabezado de trazabilidad. Verificar que `pendientes/` queda sin scripts del change.
- [x] 4.2 Actualizar `docs/modelo-datos/administrador-proyectos.md`: marcar como corregidas las observaciones 1, 2, 3 y 9, actualizar el DER (FK de participantes hacia `PROYECTOS`) y la tabla de SP. Verificar releyendo esas secciones.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `abm/administrador_proyectos` (`1002011598`) ya está en `playwright/formularios.json`: el smoke genérico lo cubre y no hay spec que escribir. Correr `npm test -- -g "administrador_proyectos"` y verificar que pasa. Es un control de que el formulario abre: no valida estos SP, que se verifican en los grupos 2 y 3.

## Workflow follow-up

- Archivar con `jkmate-archive`. Al subir migraciones, no incluir `05-ajustar-gen-proyectos.sql`, porque su valor es propio de PLENITEST.
