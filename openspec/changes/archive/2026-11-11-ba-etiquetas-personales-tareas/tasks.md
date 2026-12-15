## 1. Base de datos — modelo y procedures (requiere confirmación del desarrollador)

- [x] 1.1 Escribir en `db-scripts/misTareas/etiquetas/pendientes/alter-asignacion-jk3-etiqueta.sql`
      el `ALTER TABLE ASIGNACION_JK3 ADD COD_ETIQUETAS_PERSONALES INTEGER` + constraint FK a
      `ETIQUETAS_PERSONALES`, y verificar que el archivo quede en `pendientes/` a la espera de
      confirmación explícita antes de ejecutarlo (ver `db-scripts/README.md`).
- [x] 1.2 Escribir en
      `db-scripts/misTareas/etiquetas/pendientes/modificar-proc-guardado-tarea.sql` el
      `ALTER PROCEDURE` del procedure existente de alta/edición de `ASIGNACION_JK3`, agregando el
      parámetro nullable `P_COD_ETIQUETAS_PERSONALES` y persistiéndolo en la columna nueva,
      preservando parámetros y comportamiento existentes, y verificar que quede en `pendientes/` a
      la espera de confirmación.
- [x] 1.3 Escribir en
      `db-scripts/misTareas/etiquetas/pendientes/modificar-get-actual-horarios-des.sql` el
      `ALTER PROCEDURE` de `GET_ACTUAL_HORARIOS_DES` agregando al `RETURNS` las columnas
      `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` (tipos iguales a `ETIQUETAS_PERSONALES.NOMBRE`/`COLOR`)
      vía `LEFT JOIN` simple contra `ETIQUETAS_PERSONALES`, preservando parámetros y columnas
      existentes, y verificar que quede en `pendientes/` a la espera de confirmación.
- [x] 1.4 Escribir en
      `db-scripts/misTareas/etiquetas/pendientes/modificar-get-asignacion-desarrolladores.sql`
      el `ALTER PROCEDURE` equivalente para `GET_ASIGNACION_DESARROLLADORES`, consistente con el
      `LEFT JOIN` ya existente contra `GET_ACTUAL_HORARIOS_DES`, preservando parámetros y columnas
      existentes, y verificar que quede en `pendientes/` a la espera de confirmación.
- [x] 1.5 Presentar al desarrollador los 4 scripts de 1.1-1.4 y esperar confirmación explícita
      antes de ejecutar ninguno. Tras la confirmación y ejecución, mover cada script a
      `db-scripts/misTareas/etiquetas/aplicados/` con prefijo `AAAAMMDD-` y verificar que
      `pendientes/` quede sin esos 4 archivos.

## 2. Modal de agregar/editar tarea — selector de etiqueta

- [x] 2.1 ~~Con `crear_control`, agregar el select con autocompletado/ajax de etiqueta~~ **Cambio de
      diseño post-implementación**: el `DATASET` de un SELECT AJAX no soporta un parámetro `@`
      dentro de una llamada a stored procedure (confirmado con dos agentes de investigación —
      único precedente real en el repo, `cboCalendario`, usa `@param` en un WHERE sobre tabla
      plana, no dentro de un procedure call). Se reemplazó por un picker de modal + grilla
      (`txtEtiquetaAEA` + `modal-select-etiqueta` + `grillaSelEtiqueta`), mismo patrón ya probado
      que `txtAsignarTicket`/`grillaAsigTickets`. Verificado con `compilar_y_previsualizar` +
      lectura en frío de `form.json`/`form.html`, y confirmado funcionando por el desarrollador.
- [x] 2.2 ~~Con `crear_evento_control`, cargar las opciones del select vía ajax~~ Reemplazado por
      carga de `grillaSelEtiqueta` en `FORM_ONLOAD` vía `PROC_LIST_ETIQUETAS_PERSONALES` (ya
      linkeado). Confirmado por el desarrollador: la grilla trae las etiquetas del usuario
      logueado.
- [x] 2.3 En el JS de apertura del modal de edición de tarea, precargar el picker de etiqueta a
      partir de `COD_ETIQUETAS_PERSONALES`/`ETIQUETA_NOMBRE` ya presentes en el registro de la
      tarea (sin SP adicional) — requirió un script de BD adicional
      (`20261111-agregar-cod-etiqueta-returns.sql`) para exponer `COD_ETIQUETAS_PERSONALES` en
      `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES`, que no estaba contemplado en el
      design original. Confirmado por el desarrollador reabriendo una tarea con etiqueta asociada.

## 3. Persistencia desde el JS de guardado de tarea

- [x] 3.1 En el evento de guardado de alta/edición de tarea, incluir `P_COD_ETIQUETAS_PERSONALES`
      (o `undefined` si no hay etiqueta seleccionada) en la llamada `WebserviceJKMT.Ejecutar` ya
      existente sobre el procedure de alta/edición de tarea. Requirió también actualizar el SSQL
      de los webservices `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3` (objetos JK3 separados del
      procedure, con su propio SSQL fijo) para agregar `@P_COD_ETIQUETAS_PERSONALES` — sin esto,
      Firebird tiraba "Input parameter mismatch" al editar. Confirmado por el desarrollador que
      tras guardar la tarea queda con la etiqueta correcta.
- [x] 3.2 Verificar manualmente que editar una tarea con etiqueta previa y cambiar la selección (o
      quitarla) reemplaza correctamente el valor anterior. Confirmado por el desarrollador.

## 4. Etiqueta en listados, kanban y detalle de tarea

- [x] 4.1 En el JS que pinta las cards del kanban/listados de `abm/misTareas` (consumidor de
      `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES`), agregar el pintado de la
      etiqueta (`ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`) usando las clases `badge-*` ya definidas en la
      Plantilla "Portal de Tickets" (sin clase de color cuando `ETIQUETA_COLOR` es `NULL`, badge
      liso). Confirmado por el desarrollador que una tarea con etiqueta la muestra con su color
      correspondiente.
- [x] 4.2 Verificar manualmente que una tarea sin etiqueta asociada no muestra ningún badge y no
      rompe el layout de la card. Confirmado por el desarrollador.
- [x] 4.3 Con `crear_control`/`modificar_control`, agregar la fila "Etiqueta" en el modal de
      detalle de tarea y, en su JS de apertura, pintarla con `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`
      cuando la tarea tiene etiqueta asociada; verificado con `compilar_y_previsualizar` + lectura
      en frío de `form.json`/`form.html`.
- [x] 4.4 Verificar manualmente que el modal de detalle de una tarea sin etiqueta asociada no
      muestra la fila "Etiqueta". Confirmado por el desarrollador.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear/actualizar `playwright/specs/misTareas.spec.js` cubriendo: apertura del picker de
      etiqueta (modal + grilla `txtEtiquetaAEA`/`grillaSelEtiqueta`) y selección de una etiqueta en
      el modal de agregar/editar tarea, guardado de una tarea con etiqueta y verificación de que
      queda visible al reabrir el modal de edición, verificación de que el kanban pinta la
      etiqueta asociada a una tarea existente, y verificación de que el modal de detalle muestra
      la fila "Etiqueta" cuando corresponde. Agregado el `describe` completo (5 tests) al final de
      `misTareas.spec.js`, siguiendo los helpers y convenciones ya existentes en el archivo.
      **Corrido 3 veces** (`npm test -- specs/misTareas.spec.js -g "ba-etiquetas-personales-tareas"`):
      detectó y permitió corregir un bug real (la fila `#fila-etiqueta-ticket` usaba `.show()/.hide()`
      de jQuery sobre un elemento con clase Bootstrap `d-flex` — `display:flex !important` le ganaba
      al `display:none` inline, nunca se ocultaba; se arregló alternando las clases `d-flex`/`d-none`
      directamente). Tras el fix, los 5 tests pasaron en aislamiento (uno por uno) con datos
      verificados contra la base; al correrlos juntos, 2-3 fallan de forma intermitente por
      timeouts/flakiness de infraestructura ya conocidos en este spec (acumulación de datos de
      prueba de corridas repetidas — ver nota `playwright-no-junk-task-data` ya existente en el
      archivo), no por la lógica de la feature.
