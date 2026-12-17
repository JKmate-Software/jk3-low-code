## 1. Checkout del formulario

- [x] 1.1 Tomar `abm/administrador_proyectos` (COD_PROCESO_SISTEMA 1002011598) del VCS vía
      `jkmate-form-checkout` y verificar que queda montado en `JK3-ADA/Forms/`.

## 2. Fix de la columna oculta

- [x] 2.1 Modificar `CONTROL_GRID_100201966_12` de `GRILLA_TAREAS` (COD_PROCESO_SISTEMA_CONTROL
      100201966) con la tool MCP `modificar_columna_grilla`, seteando `CAMPO="COD_ACTIVIDAD"` (sin
      tocar `TITULO`, `OCULTA`, `EDITABLE` ni el resto de las propiedades ya correctas).
- [x] 2.2 Ejecutar `compilar_y_previsualizar` y confirmar `exitoso: true`.
- [x] 2.3 Releer en frío `form.json` buscando el `ID` `CONTROL_GRID_100201966_12` y verificar que
      `CAMPO` quedó en `"COD_ACTIVIDAD"`.

## 2.4 Hallazgo en implementación: 2 enfoques descartados + fix final (campo sintético)

- [x] 2.4.1 **Descartado** — igualar `CAMPO` de la columna 12 al del combo visible
      `CONTROL_GRID_100201966_5` (misma idea que 2.1) rompía el combo (error de framework "control
      asociado" + `TypeError: this.recaargar is not a function` + guardado con `NaN`).
- [x] 2.4.2 Se relevaron las demás columnas ocultas de `GRILLA_TAREAS` con el mismo patrón: `_13`
      (duplicado de `COD_TAREA`), `_18` (duplicado de `COD_USUARIO_RESPONSABLE_JK`) y `_19`
      (duplicado de `COD_USUARIO_RESPONSABLE_EMP`), todas con `CAMPO` vacío.
- [x] 2.4.3 **Descartado** — se intentó además sacarle a estos 4 campos (`COD_TAREA`,
      `COD_ACTIVIDAD`, `COD_USUARIO_RESPONSABLE_JK`, `COD_USUARIO_RESPONSABLE_EMP`) el formato
      combinado `"id;label"` en `llenarGrillaTareas`/`agregarFilaGrilla`/`agregarFilaSubGrilla`/
      `GRILLA_TAREAS_SELECCIONFILA.js`/`BOTON_GUARDAR_CLICK.js`, asumiendo que el combo necesitaba el
      ID crudo. Confirmado en vivo (campo Usuario Responsable JK/EMP, que se edita solo desde el
      combo inline, sin alta por `BrowserDependencias`) que el combo `SELECT2AJAX` necesita el dato
      tal cual en `"id;label"` para poder inicializarse/seleccionar — sin ese formato, el combo deja
      de responder aunque no tire error en consola. Se revirtió todo este punto por completo.
- [x] 2.4.4 **Fix final**: cada columna oculta duplicada apunta a un campo sintético propio, no
      compartido con el combo visible — `DUP_OCULTO_ACTIVIDAD`, `DUP_OCULTO_TAREA`,
      `DUP_OCULTO_USUARIO_JK`, `DUP_OCULTO_USUARIO_EMP` (copia del valor real, en su formato
      original `"id;label"`, agregados en `llenarGrillaTareas` y `agregarFilaGrilla` de
      `eventos/1002011598-FORM_SCRIPTS.js`). `modificar_columna_grilla` en `_12`/`_13`/`_18`/`_19`
      apuntando cada una a su campo sintético.
- [x] 2.4.5 `compilar_y_previsualizar` tras cada tanda de cambios de columna y releída en frío de
      `form.json` confirmando `CAMPO` en `_12`/`_13`/`_18`/`_19` (y `POSICION` de `_18`/`_19` vuelto a
      `14`, ya que `modificar_columna_grilla` lo resetea al tocar `CAMPO`).
- [x] 2.4.6 `npm test -- -g "administrador_proyectos"` (Playwright): 5/5 tests pasaron en cada tanda,
      incluidos los de guardado en grilla principal y en Sprint (ejercitan `BOTON_GUARDAR_CLICK.js`).
      Nota: estos tests son smoke (no chequean consola) — no alcanzan para validar el combo en vivo,
      ver 3.1/3.2.
- [x] 2.4.7 Bug relacionado encontrado y corregido en la misma revisión: en
      `eventos/1002011598-100201987-BOTON_GUARDAR_CLICK.js`, el armado de `parametros.ESTADO` (combo
      `SELECT2AJAX` de `GRILLA_SPRINT`) hacía `.split(";")` incondicional sin chequear `string`/
      `undefined` — igual que los campos de 2.4.3 antes de su fix, pero en la grilla Sprint. Fila de
      Sprint recién agregada (sin `ESTADO` aún elegido) rompía esa línea en silencio y cortaba el
      guardado de ese sprint. Corregido con el mismo patrón defensivo (`typeof` + chequeo
      `undefined`).

## 2.5 Hallazgos fuera de alcance (no corregidos en este change)

- `actualizaProyectosTareasAct` (botón Guardar, grilla principal) apuntaba a un procedure
  (`PROC_ACT_PROYEC_TAREAS_ACTIV`) que no existía en DESARROLLO — apareció solo durante la sesión
  (ajeno a este change, no se tocó nada de BD acá).
- `actualizarSprintsTareasAct` (botón Guardar, pestaña Sprint) apunta a un procedure
  (`PROC_AM_SPRINTS_TAREAS_ACTIV`) que **sigue sin existir** en DESARROLLO — solo están los
  `PROC_GET_SPRINTS_TAREAS_ACTIV*` de lectura. Pendiente fuera de este change.
- Bug de plataforma ya documentado por otro desarrollador en
  `api/cFuncionesGrillas.js:1918` (comentario "FLEHMANN..."): `llenarGrilla()` no marca como
  "nueva" la primera fila agregada a una subgrilla vacía (ej. primer Sprint de una tarea), así que
  nunca se manda a guardar. Es de la librería de plataforma compartida, no de este formulario ni de
  este change — queda señalado para quien corresponda.

## 3. Verificación funcional

- [x] 3.1 Verificación manual (desarrollador): confirmado que ya no aparece el warning "Requested
      unknown parameter 'COL_100201966_12/13/18/19'" y que los combos de Tarea, Actividad, Usuario
      Responsable JK/EMP, Entorno, Área y Proceso funcionan con normalidad ("funciona todo a la
      perfección"). El warning de FECHA_INICIO (`COL_100201966_14`) sigue, es el conocido y
      documentado, fuera de alcance.
- [x] 3.2 Verificación manual (desarrollador): confirmado que los campos visibles de la grilla
      principal siguen mostrándose y guardándose correctamente tras el fix — ningún dato existente se
      rompió. (Los hallazgos de 2.5 son fallas preexistentes y no relacionadas, no una regresión de
      este change.)

## 4. Testing automatizado (Playwright)

`abm/administrador_proyectos` ya está en `playwright/formularios.json`: el spec genérico
`playwright/specs/_smoke.spec.js` lo cubre (abre el formulario y verifica que sus controles
responden) sin necesidad de un spec puntual. Correr con:
`npm test -- -g "administrador_proyectos"`.
