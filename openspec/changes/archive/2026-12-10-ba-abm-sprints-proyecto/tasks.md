## 1. Repuntar el formulario a PROYECTOS_SPRINTS

- [x] 1.1 Confirmar con `obtener_estado_formulario`/lectura fresca de `form.json` qué tool MCP
  permite cambiar `NOMBRE_TABLA` de cabecera del formulario (1111210178) de
  `SPRINTS_TAREAS_ACTIVIDADES` a `PROYECTOS_SPRINTS`; si no hay tool equivalente a
  `modificar_cabecera_reporte` para formularios, preguntar al desarrollador antes de continuar.
  (Confirmado: no existe tool MCP equivalente. Se usó el stored procedure de sistema
  `PROC_UPD_PROCESO_SISTEMA_JK3`, redactado en
  `db-scripts/sprints_tareas_actividades/pendientes/`, aplicado por el desarrollador tras
  confirmación explícita y movido a `aplicados/20261210-...sql`.)
- [x] 1.2 Aplicar el repunte de `NOMBRE_TABLA` con la tool confirmada en 1.1 y verificar con
  `compilar_y_previsualizar` + lectura fresca de `form.json` que la cabecera quedó apuntando a
  `PROYECTOS_SPRINTS`. (Verificado: `form.json` y `obtener_estado_formulario` muestran
  `NOMBRE_TABLA: PROYECTOS_SPRINTS`, `GENERADOR: GEN_PROYECTOS_SPRINTS`,
  `CLAVE_PRIMARIA: COD_SPRINT`.)
- [x] 1.3 Renombrar el `NOMBRE` del formulario de "Sprint de Proyectos" a "Sprints de Proyecto" con
  la misma tool de cabecera, y verificar el cambio en `form.json`. (Verificado: `NOMBRE: "Sprints de
  Proyecto"`.)

## 2. Control COD_PROYECTO

- [x] 2.1 ~~Confirmar con el desarrollador si ya existe un stored procedure de listado de
  `PROYECTOS`~~ — sin objeto: confirmado que el patrón `SELECT AJAX` de este formulario (`ESTADO`,
  `COD_AGENDA`) y de `abm/proyectos` (`COD_CLIENTE`) resuelve sus opciones con SQL crudo en
  `DATASET`, sin webservice dedicado. Ver `design.md` - Decisions.
- [x] 2.2 ~~Exponer el SP con `crear_webservice_desde_procedure`~~ — sin objeto, mismo motivo que
  2.1.
- [x] 2.3 Crear el control `COD_PROYECTO` con `crear_control`, tipo `SELECT AJAX`, marcado
  `REQUERIDO`, dataset `SELECT COD_PROYECTO, NOMBRE_PROYECTO FROM PROYECTOS ORDER BY
  NOMBRE_PROYECTO` (`CAMPO_CLAVE_DATASET: COD_PROYECTO`, `CAMPO_DESC_DATASET: NOMBRE_PROYECTO`), y
  verificar con `compilar_y_previsualizar` + lectura fresca de `form.html` que el control se
  renderiza como select AJAX. (Verificado: `COD_PROCESO_SISTEMA_CONTROL` 170772777, render
  `<select id="COD_PROYECTO">` con `data-NOMBRE_CONTROL="SELECT AJAX - #COD_PROYECTO"`.)

## 3. Desactivar controles ajenos a PROYECTOS_SPRINTS

- [x] 3.1 Desactivar (`ACTIVO: 0`, no eliminar) con `modificar_control` los controles
  `HORA_INICIO_TIMESTAMP`, `HORA_FIN_TIMESTAMP`, `CONTROL_FORM_111747077` (`DURACION_REAL`) y
  `CONTROL_FORM_111747078` (`DURACION_ESTIMADA`), y verificar con `compilar_y_previsualizar` +
  lectura fresca de `form.html` que ya no aparecen visibles. (Verificado: los 4 controles
  (`COD_PROCESO_SISTEMA_CONTROL` 11112633, 11112648, 111747077, 111747078) ya no aparecen en
  `form.json`/`form.html` tras compilar.)

## 4. Eventos del formulario

- [x] 4.1 Leer el código actual de `FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD` y
  `FORM_ONBEFOREUPDATERECORD` en `eventos/` y detectar cualquier referencia a los controles
  desactivados en el punto 3.1. (Los 3 eventos referenciaban `HORA_INICIO_TIMESTAMP`/
  `HORA_FIN_TIMESTAMP`; ninguno referenciaba `DURACION_REAL`/`DURACION_ESTIMADA`. Confirmado
  además, revisando `abm/proyectos` como ABM table-bound comparable, que la plataforma hace el
  INSERT/UPDATE real de forma automática por `NOMBRE_TABLA`+`CAMPO` de los controles — estos 3
  eventos son hooks de validación/transformación, `return true/false`, no SQL manual.)
- [x] 4.2 Editar directo el `.js` de `FORM_ONLOADRECORD` (evento ya existente) para que cargue los
  valores desde `PROYECTOS_SPRINTS` por `COD_SPRINT`, comentando (no borrando) cualquier bloque
  dependiente de controles desactivados con un comentario fechado. (La carga en sí ya es automática
  por el binding de la plataforma tras el repunte de 1.x; se comentó el formateo de timestamps
  obsoleto y se agregó un bloqueo de `COD_PROYECTO` en edición. Versión final, tras el fix de 5.1:
  `$("#COD_PROYECTO").SelectJKMT().disabled()` condicionado a `$("#abm-accion").val() === "1"` — no
  `prop("disabled", true)` sin condición, que rompía también el alta, ver 5.1.)
- [x] 4.3 Editar directo el `.js` de `FORM_ONBEFOREINSERTRECORD` para que inserte en
  `PROYECTOS_SPRINTS` con `COD_PROYECTO`, `DESCRIPCION`, `FECHA_INICIO`, `FECHA_FIN`, `ESTADO`,
  `COD_AGENDA` y `OBSERVACIONES`, validando que `COD_PROYECTO` y `DESCRIPCION` estén completos
  antes de continuar (`return false` si falta alguno). (El INSERT lo hace la plataforma
  automáticamente; el evento solo valida `COD_PROYECTO`/`DESCRIPCION` con `BSAlert` + `return
  false`, mismo patrón que `validarReferentesProyectoCompletos()` de `abm/proyectos`.)
- [x] 4.4 Editar directo el `.js` de `FORM_ONBEFOREUPDATERECORD` para que actualice el registro de
  `PROYECTOS_SPRINTS` identificado por `COD_SPRINT`, sin modificar su `COD_PROYECTO`. (El UPDATE lo
  hace la plataforma automáticamente; `COD_PROYECTO` queda protegido por el `disabled` de 4.2.)
- [x] 4.5 Compilar con `compilar_y_previsualizar` y verificar en frío (`form.json`/`form.html`) que
  los tres eventos siguen declarados y que los controles de 4.3/4.4 coinciden con los campos reales
  de `PROYECTOS_SPRINTS`. (Verificado vía `obtener_estado_formulario`: EVENTOS = ONLOADRECORD/
  ONBEFOREINSERTRECORD/ONBEFOREUPDATERECORD; controles activos = COD_PROYECTO, DESCRIPCION,
  FECHA_INICIO, FECHA_FIN, ESTADO, COD_AGENDA, OBSERVACIONES, exactamente los campos de
  `PROYECTOS_SPRINTS`.)

## 5. Verificación funcional

- [x] 5.1 Dar de alta un sprint de prueba para un proyecto existente y confirmar en
  `PROYECTOS_SPRINTS` (vía `query_database`, solo lectura) que el registro se creó con el
  `COD_PROYECTO` esperado y un `COD_SPRINT` asignado por `GEN_PROYECTOS_SPRINTS`. (Hecho por el
  desarrollador en vivo vía Claude in Chrome contra la instancia de prueba. Primer intento falló:
  `validation error for column PROYECTOS_SPRINTS.COD_PROYECTO, value *** null ***`. Causa raíz:
  `$("#COD_PROYECTO").prop("disabled", true)` agregado en 4.2 se ejecutaba también en ALTA (no solo
  en edición, al contrario de lo documentado en `esquema-eventos.json`), y un campo `disabled` queda
  afuera de la serialización del POST — el server arma el INSERT con `NULL` para esa columna.
  Corregido: se reemplazó por `$("#COD_PROYECTO").SelectJKMT().disabled()` (API propia del widget,
  bloquea sin afectar el campo oculto serializado) y se condicionó a `$("#abm-accion").val() ===
  "1"` (edición). Reintentado tras el fix: alta OK (`COD_SPRINT=7`, `COD_PROYECTO=4`), y edición
  subsiguiente de ese mismo registro también OK sin alterar `COD_PROYECTO`. Verificado por
  `query_database`: `{COD_SPRINT:7, COD_PROYECTO:4, DESCRIPCION:"Sprint de prueba QA 2"}`.)
- [x] 5.2 Confirmar que `PROC_GET_SPRINT_X_PROYECTO` para ese `COD_PROYECTO` incluye el sprint
  recién creado en su resultado (vía `query_database`, solo lectura). (El procedure real se llama
  `PROC_GET_SPRINT_PARA_PRJ` — `PROC_GET_SPRINT_X_PROYECTO` no existe en la base, error de nombre en
  proposal.md/design.md/spec.md, corregido en esos archivos. Verificado: `SELECT * FROM
  PROC_GET_SPRINT_PARA_PRJ(4, 0, 0)` incluye `COD_SPRINT=7`.)

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear/actualizar `playwright/specs/sprints_tareas_actividades.spec.js` cubriendo: alta de
  sprint con `COD_PROYECTO` y `DESCRIPCION` completos (caso éxito), intento de alta sin
  `COD_PROYECTO` (caso rechazo) y edición de un sprint existente (`ESTADO`) con verificación de que
  `COD_PROYECTO` no cambia. (3/3 tests OK, corridos con `npm test -- specs/sprints_tareas_actividades.spec.js`
  contra la instancia `CREAR` real.)
