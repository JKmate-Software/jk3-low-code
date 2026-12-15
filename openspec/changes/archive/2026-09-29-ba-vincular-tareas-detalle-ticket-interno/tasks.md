## 1. Dependencias del formulario

- [x] 1.1 Revisar `JK3-ADA/Forms/170421176-detalleTicketInterno/dependencias/dependencias.json` y
      verificar si `GET_ASIGNACION_DESARROLLADORES`, `UDP_ASIGNACION_JK3` y `SET_ASIGNACION_JK3` ya
      están linkeados a `detalleTicketInterno`. Si falta alguno, mostrar tabla de lo detectado y
      pedir confirmación explícita del desarrollador antes de linkear con
      `linkear_webservice_formulario`.
      **Nota (apply, 2026-09-29)**: se detectó que `GET_ASIGNACION_DESC` (el WS originalmente
      previsto en el proposal/design) no trae los campos que `UDP_ASIGNACION_JK3` necesita — se
      reemplazó por `GET_ASIGNACION_DESARROLLADORES` con confirmación del desarrollador; ver
      `design.md`. Los 3 webservices (`GET_ASIGNACION_DESARROLLADORES` cod 1600140,
      `UDP_ASIGNACION_JK3` cod 1600135, `SET_ASIGNACION_JK3` cod 1600134) quedaron linkeados a
      `detalleTicketInterno` (170421176) tras confirmación explícita.

## 2. Flujo "vincular tarea" (tarea existente)

- [x] 2.1 Crear con `crear_control` el botón "vincular tarea" en `detalleTicketInterno` (BUTTON,
      `RESPONSIVE` acorde al resto de la barra de acciones del ticket) y verificar su `ID` en
      `form.json` tras compilar.
      **Nota (apply)**: `BTN_VINCULAR_TAREA` (controlId 170772556), dentro de un nuevo contenedor
      `DIV_ACCIONES_TAREAS` (170772555) agregado como toolbar arriba de `GRID_TAREAS`.
- [x] 2.2 Crear con `crear_control` la modal de selección (contenedor MODAL) y dentro un control
      `SELGRID` nuevo (ej. `GRID_SELECT_ASIG_TICKET`) con clases `tabla-reducida tabla-select`, más
      un botón "Vincular" dentro de la modal — todo vía tools MCP, sin editar `form.json`/`form.html`
      a mano.
      **Nota (apply)**: `modal-vincular-tarea` (170772558) con `GRID_SELECT_ASIG_TICKET` (170772559,
      columnas Nombre/Estado) y botón `BTN_CONFIRMAR_VINCULAR_TAREA` (170772560).
- [x] 2.3 Con `crear_evento_control`, crear el evento CLICK del botón "vincular tarea": abre la
      modal y llena `GRID_SELECT_ASIG_TICKET` con
      `WebserviceJKMT.Ejecutar('GET_ASIGNACION_DESARROLLADORES', { IN_COD_DESARROLLADOR: codDesarrollador, IN_TERMINADAS: 0 }, ...)`
      → `FuncionesGrillas.llenarGrilla`. Registrar el evento `SeleccionFila` de la grilla (mismo
      patrón que `grillaselectasig_SELECCIONFILA` en `misTareas`) guardando la fila seleccionada en
      una variable de módulo. Verificar manualmente (o con Playwright) que seleccionar una fila no
      dispara ninguna acción.
      **Nota (apply)**: handler `SeleccionFila` + `var tareaVincularSeleccionada`/`var codDesarrollador`
      agregados a `170421176-FORM_SCRIPTS.js` (necesario: cada evento CLICK compila a una función
      separada, así que el estado compartido entre "abrir modal" y "confirmar vincular" tiene que
      vivir en una var de script top-level, igual que `agregandoTarea`/`editandoTarea` en
      `misTareas`). Verificación de "seleccionar no dispara nada" queda pendiente de 5.1/6.1.
- [x] 2.4 Con `crear_evento_control`, crear el evento CLICK del botón "Vincular" de la modal: toma la
      fila guardada por el handler de `SeleccionFila`, arma el payload igual al de `editarTarea()` de
      `misTareas` pero con `NRO_TICKET = codReclamo`, y ejecuta
      `WebserviceJKMT.Ejecutar('UDP_ASIGNACION_JK3', params, ...)`. En el callback exitoso: cierra la
      modal y llama a `recargarTareas()`. Verificar que `GRID_TAREAS` muestra la tarea recién
      vinculada tras compilar y previsualizar.
      **Nota (apply)**: verificación funcional real (vincular y ver la grilla actualizarse) queda
      pendiente de 6.1 (Claude in Chrome contra la instancia real) — esta task cubre estructura +
      compilación, no ejecución.

## 3. Flujo "vincular tarea nueva"

- [x] 3.1 Crear con `crear_control` el botón nuevo "vincular tarea nueva" en `detalleTicketInterno`.
      **Nota (apply)**: `BTN_VINCULAR_TAREA_NUEVA` (controlId 170772557), en el mismo
      `DIV_ACCIONES_TAREAS`.
- [x] 3.2 Clonar con `crear_control` los controles del modal `#modal-agregar-tarea` de `misTareas`
      (campos de nombre, tipo, descripción, desarrollador, prioridad, horas estimadas, proceso,
      empresa, fecha de compromiso) dentro de un modal nuevo en `detalleTicketInterno`, **sin**
      incluir el control equivalente a `#txtAsignarTicket` visible (o creado pero oculto por
      `RESPONSIVE`/estilo desde el propio evento, ver 3.3).
      **Nota (apply)**: `modal-vincular-tarea-nueva` (170772561) con `txtNombreVinc`, `selTipoVinc`,
      `descripcionVinc`, `selDesVinc`, `selDesRespVinc`, `selPrioridadVinc`, `horasEstimadasVinc`,
      `selProcesoSisVinc`, `selEmpresaVinc`, `fechaCompromisoVinc` y botón
      `BTN_GUARDAR_VINCULAR_TAREA_NUEVA`. No se creó ningún control equivalente a `#txtAsignarTicket`
      (ni su modal de búsqueda de ticket asociada) — `NRO_TICKET` se fija por código en 3.4, más
      simple que crear+ocultar.
- [x] 3.3 Con `crear_evento_control`, crear el evento CLICK del botón "vincular tarea nueva": abre
      el modal nuevo, limpia los campos (mismo patrón que
      `170421183-170422483-CONTROL_FORM_170422483_CLICK.js`) y oculta el contenedor del campo de
      ticket asociado con `.parent().hide()` si el control se creó visible.
      **Nota (apply)**: no aplica el `.parent().hide()` porque no se creó el control (ver 3.2).
- [x] 3.4 Con `crear_evento_control`, crear el evento CLICK del botón "Guardar" del modal nuevo:
      replica las validaciones y el payload de `guardarNuevaTarea()` de `misTareas`, fijando
      `NRO_TICKET = codReclamo` en vez de leerlo de un control, y ejecuta
      `WebserviceJKMT.Ejecutar('SET_ASIGNACION_JK3', params, ...)`. En el callback exitoso: cierra
      el modal y llama a `recargarTareas()`.
      **Nota (apply)**: verificación funcional real queda pendiente de 6.1.

## 4. Compilación y verificación final

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre `detalleTicketInterno` y esperar
      `exitoso: true`.
      **Nota (apply)**: `compiladoExitosamente: true`.
- [x] 4.2 Releer `form.json`/`form.html` en frío (buscar los `ID` puntuales de los controles nuevos)
      y confirmar que los 2 botones, la grilla seleccionable, y los 2 modales existen con las
      propiedades esperadas (tags HTML correctos, clases `tabla-reducida tabla-select` en la
      grilla).
      **Nota (apply)**: confirmado — botones como `<button>`, grilla como `div.datagrid.tabla-reducida.tabla-select`,
      ambos modales presentes con sus IDs.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/detalleTicketInterno.spec.js` cubriendo: click en
      "vincular tarea" abre la modal con la grilla poblada; seleccionar una fila no dispara ninguna
      llamada de red; click en "Vincular" ejecuta `UDP_ASIGNACION_JK3` y recarga `GRID_TAREAS`;
      cerrar la modal sin vincular no modifica nada.
      **Nota (apply, 2026-09-29)**: `npm test -- specs/detalleTicketInterno.spec.js` (confirmación
      explícita del desarrollador antes de correrlo) — 10/10 tests OK, los 4 de este bloque incluidos.
- [x] 5.2 Cubrir en el mismo spec: click en "vincular tarea nueva" abre el modal sin el campo de
      ticket visible; guardar crea la tarea con `SET_ASIGNACION_JK3` y recarga `GRID_TAREAS`;
      cancelar no crea nada.
      **Nota (apply, 2026-09-29)**: mismos 10/10 tests OK, los 3 de este bloque incluidos.

## 6. Testing con Claude in Chrome

- [x] 6.1 Contra la instancia de desarrollo, ejercitar manualmente ambos flujos completos (vincular
      tarea existente propia, crear y vincular tarea nueva) sobre un ticket interno real, y
      confirmar con captura que `GRID_TAREAS` se actualiza en cada caso antes de dar la tarea por
      terminada.
      **Nota (apply, 2026-09-29)**: verificación manual confirmada explícitamente por el
      desarrollador tras una ronda de bugs encontrados en el propio testing manual (no cubiertos
      por las tasks originales, resueltos en esta misma sesión):
      - Vincular tarea existente daba `"The input string '' was not in a correct format."` -
        `UDP_ASIGNACION_JK3` recibía como `''` los campos opcionales de la tarea (proceso, empresa,
        responsable, fecha de compromiso, etc.) cuando no tenían valor cargado. Fix en
        `BTN_CONFIRMAR_VINCULAR_TAREA_CLICK.js`: se le hace `delete` a cualquier clave de `params`
        que llegue en `''`/`null`/`undefined` antes de llamar a `WebserviceJKMT.Ejecutar` (poner el
        valor en `undefined` sin borrar la clave NO alcanza - el wrapper igual la serializa como
        vacía).
      - Botón "Ver" de `GRID_TAREAS`: ya filtraba por `COD_DESARROLLADOR` en
        `recargarTareas()`, pero `PROC_GET_TAREAS_ASOCIADAS` no devolvía esa columna - resuelto con
        el script `db-scripts/detalleTicketInterno/aplicados/20260929-agregar_cod_desarrollador_get_tareas_asociadas.sql`
        (confirmado y ejecutado por el desarrollador).
      - Tareas con ticket ya asociado: confirmado que el filtro en `BTN_VINCULAR_TAREA_CLICK.js` ya
        las excluía correctamente del listado para vincular.
      - Layout: la grilla de "vincular tarea" quedó envuelta en un `PANEL` con clase
        `panel-sin-header` (control 170772573) y el botón "Vincular" reordenado abajo a la derecha;
        los campos de "vincular tarea nueva" se reordenaron (el campo Nombre tenía `ORDEN` 11 y
        quedaba después del botón Guardar) con "Guardar" al final.
      - A pedido del desarrollador, los botones "Vincular tarea"/"Vincular tarea nueva" se movieron
        al header del panel "Tareas internas asociadas" (`CONTROL_FORM_17042231`), vía su propiedad
        `TEXTO` (mecanismo confirmado con el desarrollador, no documentado en
        `skills/esquema-propiedades.json` para tipo PANEL), enganchados por `id` en
        `FORM_ONLOAD.js` reusando las funciones ya compiladas `BTN_VINCULAR_TAREA_CLICK`/
        `BTN_VINCULAR_TAREA_NUEVA_CLICK`. El toolbar viejo (`DIV_ACCIONES_TAREAS`, 170772555) con los
        botones duplicados queda a cargo del desarrollador para borrarlo manualmente.
      - Lección recurrente de esta sesión: editar un evento ya existente (`.js` en `eventos/`) no
        siempre se refleja en el runtime sin un `compilar_y_previsualizar` posterior, a pesar de que
        la documentación del formulario dice que no hace falta - confirmado en vivo con
        `javascript_tool` (función global servida seguía siendo la vieja hasta recompilar).
