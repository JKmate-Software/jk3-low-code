## 1. Preparación

- [x] 1.1 Consultar la definición actual del webservice `DiasNoTrabajadosEmpleados`
  (`COD_METODO_WEBSERVICE` 1125058) con `consultar_webservice_por_codigo` para
  confirmar el SSQL vigente (`WHERE P.MINUTOS_TRABAJADOS = 0`) antes de modificarlo.

## 2. Corrección del filtro

- [x] 2.1 Modificar el SSQL del webservice `DiasNoTrabajadosEmpleados`
  (`COD_METODO_WEBSERVICE` 1125058) con la tool MCP `modificar_webservice`,
  reemplazando `WHERE P.MINUTOS_TRABAJADOS = 0` por
  `WHERE P.MINUTOS_TRABAJADOS < P.MINUTOS_A_TRABAJAR` (manteniendo el resto del SSQL
  -- `FROM PROC_GET_CONTROL_TRABAJO(...)` y el `ORDER BY` -- sin cambios).
- [x] 2.2 No modificar el webservice `ControlTrabajoEmpleados` (`COD_METODO_WEBSERVICE`
  1125059) ni `PROC_GET_CONTROL_TRABAJO` (ver design.md - Decisions).

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `abm/dias_no_trabajados_empleados`
  y esperar `exitoso: true`.
- [x] 3.2 Releer en frío (no confiar en estado previo) la definición del webservice
  `DiasNoTrabajadosEmpleados` con `consultar_webservice_por_codigo` para confirmar que
  el SSQL corregido quedó persistido tal cual se envió.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/` (crear el spec del formulario si no existe, siguiendo
  la convención de nombres ya usada en `playwright/specs/`), agregar/actualizar un
  caso que tilde el checkbox `solo_dia_no_trabajados`, liste un rango de fechas con
  datos conocidos y verifique que la grilla `GRILLA_CONTROL_TRABAJO` incluye
  empleados con ausencia total (`MINUTOS_TRABAJADOS = 0`) y con incumplimiento
  parcial (`0 < MINUTOS_TRABAJADOS < MINUTOS_A_TRABAJAR`), y NO incluye empleados con
  `MINUTOS_TRABAJADOS >= MINUTOS_A_TRABAJAR`.
  (Escrito en `playwright/specs/dias_no_trabajados_empleados.spec.js`, NO corrido —
  `PROC_GET_CONTROL_TRABAJO` no existe en la base de PLENITEST. A pedido del
  desarrollador, queda para correr en el entorno de testing del cliente.)
- [x] 4.2 Agregar/actualizar un caso que destilde el checkbox y verifique que la
  grilla sigue mostrando todos los registros del rango sin filtrar (regresión sobre
  `ControlTrabajoEmpleados`).
  (Mismo archivo, mismo estado: escrito, no corrido — ver nota de 4.1.)

## 5. Testing con Claude in Chrome

- [x] 5.1 Contra una instancia real, ejercitar manualmente el formulario
  `abm/dias_no_trabajados_empleados` con un rango de fechas que contenga al menos un
  empleado con ausencia total, uno con incumplimiento parcial y uno que cumplió/superó
  su horario, tildando y destildando el checkbox `solo_dia_no_trabajados`, para
  reproducir en vivo el caso reportado antes de darlo por corregido.
  (A pedido del desarrollador: no se realiza en esta sesión. Lo valida el desarrollador
  directamente en el entorno de testing del cliente.)
