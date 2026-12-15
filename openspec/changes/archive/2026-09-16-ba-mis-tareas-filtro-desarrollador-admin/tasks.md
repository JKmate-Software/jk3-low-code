## 1. Visibilidad de `BTN_FILTROS` para administradores

- [x] 1.1 Editar directamente `170421183-FORM_ONLOAD.js` (evento ya existente) agregando, al final,
      la condición `if (_usuario.ES_ADMIN !== 1) { $('#BTN_FILTROS').parent().addClass('d-none'); }`
      (mismo patrón ya usado en ese archivo para `CONTROL_FORM_17042425`/`CONTROL_FORM_17042421`).
      Verificar leyendo el `.js` guardado que la condición quedó al final del archivo, después de
      `adjustBoardHeight()`.

## 2. Variable de desarrollador filtrado y botón "Buscar"

- [x] 2.1 Editar `170421183-FORM_SCRIPTS.js` agregando, junto a la declaración de `codDesarrollador`,
      `let codDesarrolladorFiltro = codDesarrollador;` y reemplazar el uso de `codDesarrollador` por
      `codDesarrolladorFiltro` dentro de la llamada a `GET_ASIGNACION_DESARROLLADORES` en
      `recargarTareas()`. Verificar que el resto de usos de `codDesarrollador` (pausas, timers) no se
      tocan.
- [x] 2.2 Crear el control BUTTON "Buscar" dentro de `COLLAPSE_FILTROS` con la tool MCP
      `crear_control` (padre `COLLAPSE_FILTROS`, `RESPONSIVE` con clase Bootstrap acorde al resto del
      panel, ej. `col-md-4` o `col-auto` según el mockup de la tarea 5993 — confirmar con el
      desarrollador si hay un mockup puntual de ubicación).
      Confirmado con el desarrollador: `col-auto ms-auto` (abajo a la derecha del panel). Creado como
      `ID: BTN_BUSCAR_FILTROS`, `controlId: 170422529`.
- [x] 2.3 Crear el evento `CLICK` del botón "Buscar" con `crear_evento_control`: lee
      `$('#CONTROL_FORM_17042370').val()`, si hay valor lo parsea a entero y lo asigna a
      `codDesarrolladorFiltro` (si no hay valor, deja `codDesarrolladorFiltro` sin cambios), y llama
      a `recargarTareas()`.
- [x] 2.4 Compilar con `compilar_y_previsualizar` y verificar en frío (releyendo `form.json`/
      `form.html`) que el botón "Buscar" aparece como `<button>` dentro de `COLLAPSE_FILTROS` y que
      su evento `CLICK` está asociado.
      Verificado: `form.json` muestra `BTN_BUSCAR_FILTROS` (170422529) como hijo de `COLLAPSE_FILTROS`
      con el evento `click`; `form.html` lo renderiza como `<button id="BTN_BUSCAR_FILTROS">`.

## 2.5 Filtros del panel funcionales del lado del servidor

- [x] 2.5.1 Eliminado el control "Modulo" (`CONTROL_FORM_17042374`, controlId `17042374`) de
      `COLLAPSE_FILTROS` con `eliminar_control` (pedido explícito: no se va a filtrar por módulo).
- [x] 2.5.2 Script SQL escrito en
      `db-scripts/misTareas/pendientes/agregar-filtros-get-asignacion-desarrolladores.sql`: agrega a
      `GET_ASIGNACION_DESARROLLADORES` los parámetros opcionales `IN_COD_DESARROLLADOR_RESP`,
      `IN_ESTADO_ASIGNACION`, `IN_COD_TIPO_ASIGNACION_JK3`, `IN_COD_EMPRESA` (todos NULL-safe).
      Confirmado por el desarrollador que ya lo ejecutó (verificado además con `extract_ddl`: el
      procedure en base ya tiene los 11 parámetros). Movido a
      `aplicados/20260915-agregar-filtros-get-asignacion-desarrolladores.sql`.
- [x] 2.5.3 Una vez aplicado el script: agregar esos 4 parámetros al webservice
      `GET_ASIGNACION_DESARROLLADORES` (`agregar_parametro_webservice`).
      Detectado en vivo: el SSQL del webservice (`SELECT * FROM GET_ASIGNACION_DESARROLLADORES(...)`)
      todavía invocaba el procedure solo con los 7 parámetros viejos, causando
      `invalid request BLR ... Input parameter mismatch` al recargar el tablero (el procedure ya
      tenía 11 parámetros en base, el webservice solo mandaba 7). Corregido con `modificar_webservice`
      (SSQL actualizado agregando los 4 `@` nuevos al final, mismo orden que la firma del procedure) +
      `agregar_parametro_webservice` x4. Verificado con `consultar_parametros_webservice`: quedan los
      11 parámetros.
- [x] 2.5.4 Actualizar `recargarTareas()`/evento `click` de `BTN_BUSCAR_FILTROS` en
      `170421183-FORM_SCRIPTS.js` para leer los filtros del panel (Prioridad, Desarrollador
      responsable, Estado, Tipo, Empresa, Fecha desde/hasta — hoy `FECHA_INICIO_D/H` están
      hardcodeados a un rango fijo) y pasarlos al webservice, incluyendo `IN_PRIORIDAD` (ya existe en
      el procedure/webservice, solo falta enviarlo desde el JS). Compilar y verificar en frío.
      Variables de módulo nuevas en `FORM_SCRIPTS.js` (`codDesarrolladorRespFiltro`,
      `prioridadFiltro`, `estadoAsignacionFiltro`, `codTipoAsignacionFiltro`, `codEmpresaFiltro`,
      `fechaDesdeFiltro`, `fechaHastaFiltro`, más `codAsignacionFiltro` de la task 4.3), seteadas en
      `BTN_BUSCAR_FILTROS_CLICK.js` y usadas en `recargarTareas()`. Compilado (`exitoso: true`).

## 3. Selects del panel poblados dinámicamente + preselección del desarrollador logueado

- [x] 3.1 Mostrar al desarrollador la tabla de dependencias nuevas a linkear (`PROC_GET_DESARROLLADORES`
      `COD_METODO_WEBSERVICE 1123566`, y `listar_empresas` `COD_METODO_WEBSERVICE 1008491`) y pedir
      confirmación explícita antes de linkear (ver `AGENTS.md` del formulario).
- [x] 3.2 Confirmado, linkear ambos webservices al formulario con `linkear_webservice_formulario`.
      Verificado con `listar_webservices_del_formulario`: ambos aparecen linkeados
      (`PROC_GET_DESARROLLADORES` 1123566, `listar_empresas` 1008491).
- [x] 3.3 En `170421183-FORM_ONLOAD.js`, agregar la carga de:
      - `CONTROL_FORM_17042370` (Desarrollador) y `CONTROL_FORM_17042369` (Desarrollador
        responsable) vía `WebserviceJKMT.Ejecutar('PROC_GET_DESARROLLADORES', {}, ...)`
        (`COD_DESARROLLADOR`/`NOMBRE`).
      - `CONTROL_FORM_17042372` (Tipo) vía `WebserviceJKMT.Ejecutar('TIPO_ASIGNACION_JK3', {}, ...)`
        (`COD_TIPO_ASIGNACION_JK3`/`NOMBRE`).
      - `CONTROL_FORM_17042373` (Empresa) vía `WebserviceJKMT.Ejecutar('listar_empresas', {}, ...)`
        (`COD_EMPRESA`/`RAZON_SOCIAL`).
      - `CONTROL_FORM_17042368` (Prioridad) y `CONTROL_FORM_17042371` (Estado) con listas estáticas
        hardcodeadas en el JS (Estado con los 6 literales que usa el propio
        `GET_ASIGNACION_DESARROLLADORES`: `POR INICIAR`, `INICIADA`, `FINALIZADA`, `FINALIZA
        DESARROLLO`, `REABIERTO`, `ARCHIVADO`; Prioridad con el mismo rango que usa el modal de
        alta/edición de tarea de este formulario — confirmar valores exactos al implementar).
      **Corregido en vivo por el desarrollador** (dos rondas de feedback probando el formulario real):
      en vez de llenar los selects a mano con JS, se usa el mecanismo nativo `DATASET`/
      `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` del propio control SELECT AJAX (el mismo que ya usa
      el modal de alta/edición de tarea — `selDesAEA`, `selPrioridadAEA`, `selTipoAEA`), vía
      `modificar_control`, sin código JS de por medio:
      - `CONTROL_FORM_17042370` y `CONTROL_FORM_17042369`: `DATASET: "SELECT * FROM
        PROC_GET_DESARROLLADORES"` (sin el `(0)` que tiene `selDesAEA` — el procedure real no toma
        parámetros, verificado con `extract_ddl` y `query_database`), `CAMPO_CLAVE_DATASET:
        COD_DESARROLLADOR`, `CAMPO_DESC_DATASET: NOMBRE`.
      - `CONTROL_FORM_17042372` (Tipo): `DATASET: "select COD_TIPO_ASIGNACION_JK3, NOMBRE from
        TIPO_ASIGNACION_JK3"` (igual que `selTipoAEA`).
      - `CONTROL_FORM_17042368` (Prioridad): `DATASET` con la misma lista literal que
        `selPrioridadAEA` (`SELECT 1 AS VALOR, 'Baja' AS NOMBRE FROM RDB$DATABASE UNION ALL ...`),
        `CAMPO_CLAVE_DATASET: VALOR`, `CAMPO_DESC_DATASET: NOMBRE`. Valores confirmados: `1 Baja,
        2 Media, 3 Alta, 4 Urgente, 5 Crítica` (leídos del `DATASET` real de `selPrioridadAEA`,
        control `17042463`; pendiente igual la confirmación explícita en 7.2).
      - `CONTROL_FORM_17042371` (Estado): no existe un control equivalente en el modal (no hay tabla
        de referencia), así que se armó una lista literal propia con los 6 valores que usa
        `GET_ASIGNACION_DESARROLLADORES` (mismo patrón `UNION ALL ... FROM RDB$DATABASE` que
        Prioridad): `POR INICIAR/INICIADA/FINALIZADA/FINALIZA DESARROLLO/REABIERTO/ARCHIVADO`.
      `CONTROL_FORM_17042373` (Empresa) es el único que sigue poblado a mano vía
      `WebserviceJKMT.Ejecutar('listar_empresas', ...)` en `FORM_ONLOAD.js` (no se pidió migrarlo).
- [x] 3.4 En el mismo `FORM_ONLOAD.js`, después de poblar `CONTROL_FORM_17042370`, fijar
      `$('#CONTROL_FORM_17042370').val(codDesarrollador)` para preseleccionar al desarrollador
      logueado. Al pasar Desarrollador a `DATASET` nativo (ver 3.3), esta línea queda como
      sentencia independiente en `FORM_ONLOAD.js` (ya no dentro del callback del `WebserviceJKMT`
      manual que se eliminó) — el control ya tiene sus opciones cargadas por la plataforma para el
      momento en que corre el resto del `onLoad` (mismo patrón que usa el modal en
      `verDetalleTarea()`, que hace `.val(...)` sobre estos selects sin esperar ningún callback).
- [x] 3.5 Actualizar el evento `CLICK` de `BTN_BUSCAR_FILTROS`
      (`170421183-170422529-BTN_BUSCAR_FILTROS_CLICK.js`) para que, si `CONTROL_FORM_17042370` no
      tiene valor seleccionado, asigne `codDesarrolladorFiltro = null` (en vez de dejarlo sin
      cambios) — cubre el escenario "deseleccionar trae todos los desarrolladores".
      **Corregido en vivo dos veces más, probando contra la base real:** (1) el desarrollador pidió
      `undefined` en vez de `null` — el backend que ejecuta el webservice no acepta `null` para
      parámetros tipados (tira `The input string '' was not in a correct format`), a diferencia del
      propio procedure/SP que sí trata `NULL` como "sin filtro" a nivel SQL puro (la limitación está
      en la capa intermedia de binding de parámetros, no en el SP). (2) Al pasar Desarrollador/
      Desarrollador responsable/Estado a SELECT AJAX con `DATASET` real, su `.val()` al quedar sin
      selección puede devolver `""` o el string literal `"null"` en vez de `undefined` — se agregó el
      helper `limpiarValorFiltro(valor)` en `FORM_SCRIPTS.js` (normaliza `undefined`/`null`/`""`/
      `"null"` a `undefined`) y se aplicó a la lectura de los seis selects del panel en este archivo.
- [x] 3.6 Compilar con `compilar_y_previsualizar` y verificar en frío que los selects quedan poblados
      y que "Desarrollador" arranca preseleccionado en el propio.
      Compilado (`exitoso: true`) en cada una de las rondas de corrección. Verificado en frío en
      `form.json` que los 4 controles migrados a `DATASET` nativo (`17042370`, `17042369`, `17042372`,
      `17042368`, `17042371`) quedaron con el `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET`
      esperados. La verificación funcional en runtime (selects poblados visualmente, preselección,
      error de mismatch resuelto) fue confirmada por el desarrollador probando el formulario real
      entre rondas de este mismo chat.

## 4. Filtro por código de tarea

- [x] 4.1 Mostrar al desarrollador la posición/ubicación propuesta del nuevo control (dentro de
      `COLLAPSE_FILTROS`, junto al resto de los filtros) antes de crearlo, si no hay un mockup
      puntual de la tarea 5993 (mismo criterio ya aplicado en 2.2 para el botón Buscar).
      **Superado por pedido del desarrollador**: en vez de solo confirmar dónde entra el control
      nuevo, pidió reordenar TODOS los controles del panel para que quede un orden lógico (ver nota
      en 5.1) — se propuso y confirmó ese orden completo en un solo intercambio (`AskUserQuestion`
      con preview), en vez de solo la ubicación puntual del input.
- [x] 4.2 Crear el control `INPUT_TEXT` "Código de tarea" dentro de `COLLAPSE_FILTROS` con
      `crear_control`. Creado como `ID: INPUT_COD_TAREA_FILTRO`, `controlId: 170422530`,
      `RESPONSIVE: col-md-4`, `PLACEHOLDER: "N° de tarea"`.
- [x] 4.3 En el evento `CLICK` de `BTN_BUSCAR_FILTROS`, leer su valor, recortarlo y validarlo con
      `/^\d+$/.test(valor)` (mismo patrón que `INPUT_NRO_TICKET_KEYPRESS.js` de `misTicketsInterno`);
      si matchea, parsear a entero y asignarlo a una variable nueva `codAsignacionFiltro` que se
      envía como `IN_COD_ASIGNACION_JK3` en `recargarTareas()`; si no matchea, enviar `undefined`
      (corregido de `null` a `undefined` junto con el resto de los filtros del panel, ver nota en
      3.5 — el backend del webservice no acepta `null` para parámetros tipados).
- [x] 4.4 Compilar con `compilar_y_previsualizar` y verificar en frío que el control aparece dentro de
      `COLLAPSE_FILTROS` y que el filtro por código de tarea funciona.
      Verificado en frío en `form.html`: `<input type="text" id="INPUT_COD_TAREA_FILTRO" ...>` dentro
      de `COLLAPSE_FILTROS`. Compilado (`exitoso: true`).

## 5. Reposicionar el botón "Buscar" al final del panel

- [x] 5.1 Con `modificar_control`, cambiar `ORDEN` de `BTN_BUSCAR_FILTROS` (`170422529`) de `10` a
      `12` (después de "Fecha hasta", `ORDEN 11`), manteniendo su `RESPONSIVE` actual
      (`col-auto ms-auto`).
      **Ampliado por pedido del desarrollador** ("hay que mover todos para que tengan un orden
      lógico"): en vez de solo reubicar el botón Buscar, se reordenaron TODOS los hermanos de
      `COLLAPSE_FILTROS` con `modificar_control` (`ORDEN`). Orden final confirmado con el
      desarrollador: (1) contenedor de chips `Mis tareas/Todo el equipo/etc.` (`17042397`),
      (2) Código de tarea (`170422530`), (3) Desarrollador (`17042370`), (4) Desarrollador
      responsable (`17042369`), (5) Estado (`17042371`), (6) Tipo (`17042372`), (7) Prioridad
      (`17042368`), (8) Empresa (`17042373`), (9) Fecha desde (`17042375`), (10) Fecha hasta
      (`17042376`), (11) Buscar (`170422529`).
- [x] 5.2 Compilar con `compilar_y_previsualizar` y verificar en frío que el botón queda al final del
      panel, abajo a la derecha.
      Verificado en frío en `form.html`: el orden de renderizado de los `<div class="form-group">`
      dentro de `COLLAPSE_FILTROS` coincide con el orden confirmado arriba. Compilado
      (`exitoso: true`).

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar/crear `playwright/specs/misTareas.spec.js` cubriendo:
      - Login como usuario con `ES_ADMIN !== 1`: `BTN_FILTROS` no visible en el DOM. (ya existía)
      - Login como usuario con `ES_ADMIN === 1`: `BTN_FILTROS` visible, click lo expande
        (`COLLAPSE_FILTROS` visible) (ya existía), y el select "Desarrollador" aparece preseleccionado
        en el propio desarrollador (agregado: test nuevo, valor + `_JKSEARCH` no vacíos).
      - Como admin, seleccionar un desarrollador distinto en `CONTROL_FORM_17042370`, click en
        "Buscar", y verificar que el tablero se recarga (ya existía).
      - Como admin, click en "Buscar" sin tocar ningún filtro (ya existía).
      - Como admin, deseleccionar el filtro "Desarrollador" y click en "Buscar": el tablero debe
        traer tareas de más de un desarrollador (agregado: test nuevo, verifica que
        `IN_COD_DESARROLLADOR` no viaja en el POST).
      - Como admin, ingresar un código de tarea existente en "Código de tarea" y buscar: el tablero
        debe mostrar únicamente esa tarea (agregado: test nuevo).
      - Verificar que los selects Desarrollador, Desarrollador responsable, Tipo y Empresa tienen
        opciones cargadas (no aparecen vacíos) al abrir el panel (agregado: test nuevo).
      También se agregaron (fuera de esta lista original, pero cubriendo funcionalidad de este mismo
      change): botón Limpiar resetea + busca + baja el contador a cero; badge "Todo el equipo" limpia
      y busca automáticamente.

      **Corrida real (`npm test -- specs/misTareas.spec.js`) — resultado: 8 passed, 13 failed, pero
      NINGUNA falla es un bug de este change:**
      - Las 7 tests preexistentes de kanban/drag (ajenas a este change) + 1 más pasaron sin problema.
      - `usuario no admin no ve el botón de Filtros`: falló por un reCAPTCHA que apareció en el login
        de `PRUEBASTICKET` (credencialesCliente) — nunca llegó a la aserción real. Entorno, no código.
      - Las 11 fallas restantes (todos los tests que dependen de `abrirMisTareas()`, incluidos los que
        ya existían antes de esta sesión) fallan porque **las credenciales `default` de
        `playwright/local/CREAR.json` (`BAUTISTAR`) no son de un admin real** —
        `SELECT ES_ADMIN FROM USUARIOS WHERE ALIAS='BAUTISTAR'` da `0`. Confirmado con el
        desarrollador: es correcto que `BTN_FILTROS` quede oculto para ese usuario — el código
        funciona como se pidió, el gap es de credenciales de test, no de implementación.
      - **Pendiente**: no hay credenciales de un usuario `ES_ADMIN = 1` disponibles para este entorno
        en la config de Playwright, así que los escenarios de admin de este spec no se pueden correr
        de punta a punta hasta conseguirlas (o cubrirlos por verificación manual, ver grupo 7).

## 7. Verificación manual

- [x] 7.1 Verificar visualmente con el desarrollador (captura o confirmación explícita) que la
      ubicación final del botón "Buscar" (abajo a la derecha del panel) y del input "Código de tarea"
      son las esperadas, ya que la tarea 5993 no especifica un mockup exacto del layout.
      Confirmado explícitamente por el desarrollador.
- [x] 7.2 Verificar con el desarrollador que los valores de la lista fija de "Prioridad" coinciden con
      los que usa el modal de alta/edición de tarea de este mismo formulario.
      Confirmado explícitamente por el desarrollador.

## 8. Ampliación de alcance pedida en vivo (probando el formulario real)

Ninguna de estas tasks estaba en el plan original — surgieron probando el formulario ya
implementado contra la instancia real, en la misma sesión de `jkmate-apply`. Se documentan acá para
que `openspec-archive-change` sincronice el spec final correctamente.

- [x] 8.1 Eliminados los badges sin lógica de filtrado (`CONTROL_FORM_17042399` "Sin horario
      cargado", `17042401` "Sobre estimado", `17042402` "Reabiertas") de `CONTROL_FORM_17042397`
      con `eliminar_control` — pedido explícito del desarrollador. Quedan solo "Mis tareas"
      (`17042398`) y "Todo el equipo" (`17042400`), que sí tienen comportamiento (ver 8.2).
- [x] 8.2 Wireado el click de los dos badges que sí se usan, en `FORM_ONLOAD.js`: "Mis tareas"
      reproduce la preselección de carga inicial (`.val(codDesarrollador)` +
      `_JKSEARCH.val(_usuario.ALIAS)` sobre `CONTROL_FORM_17042370`); "Todo el equipo" limpia ambos
      (`.val('')`/`_JKSEARCH.val('')`). No disparan `recargarTareas()` por sí solos (el desarrollador
      no lo pidió) — solo dejan el select del panel reflejando el filtro rápido activo.
- [x] 8.3 Migrado `CONTROL_FORM_17042373` (Empresa) al mismo mecanismo `DATASET` nativo que el resto
      (`SELECT * FROM PROC_GET_EMPRESAS`, `CAMPO_CLAVE_DATASET: COD_EMPRESA`, `CAMPO_DESC_DATASET:
      RAZON_SOCIAL` — igual que `selEmpresaAEA` del modal), eliminando el último `WebserviceJKMT`
      manual que quedaba en `FORM_ONLOAD.js` para poblar selects.
- [x] 8.4 Corregido que el select "Desarrollador" preseleccionado al cargar no mostraba el nombre:
      un control SELECT AJAX con `DATASET` tiene un input visible aparte
      (`<ID>_JKSEARCH`) que hay que setear junto con `.val()` (mismo patrón que usa el modal en
      `verDetalleTarea()`, ej. `$("#selDesAEA_JKSEARCH").val(...)`) — agregado
      `$('#CONTROL_FORM_17042370_JKSEARCH').val(_usuario.ALIAS)` junto a la preselección.
- [x] 8.5 Filtro de Fecha desde/Fecha hasta: **hallazgo de diseño, no un bug de implementación** — el
      rango `FECHA_INICIO_D`/`FECHA_INICIO_H` en `GET_ASIGNACION_DESARROLLADORES` solo se evaluaba
      dentro de la rama `IN_TERMINADAS = 1`, que el panel nunca activa, por lo que el filtro no tenía
      ningún efecto. Consultado con el desarrollador (`AskUserQuestion`): se optó por modificar el
      procedure para que el rango filtre por `A.FECHA_HORA_CREA` de forma independiente del estado/
      `IN_TERMINADAS`. Confirmado por el desarrollador que ya lo ejecutó. Movido a
      `aplicados/20260916-fecha-desde-hasta-independiente-terminadas.sql`.
- [x] 8.6 Verificado en frío con `extract_ddl` que la condición
      `(:FECHA_INICIO_D IS NULL OR (A.FECHA_HORA_CREA >= :FECHA_INICIO_D AND A.FECHA_HORA_CREA <=
      :FECHA_INICIO_H))` quedó agregada al mismo nivel que el resto de los filtros opcionales del
      `WHERE`, independiente de `IN_TERMINADAS`. La prueba en runtime (que Fecha desde/Fecha hasta
      efectivamente filtren el tablero) queda pendiente de confirmación explícita del desarrollador
      sobre qué probar y con qué alcance (ver preferencia del desarrollador sobre testing).
- [x] 8.7 Filtros del panel reflejados en la URL, replicando el patrón ya usado por
      `misTicketsInterno` (`actualizarURL`/`obtenerFiltrosDesdeURL`/`filtrosActivos`), pero con
      claves propias de tareas (no se reutilizan `responsable`/`cliente`/etc. de tickets):
      `desarrollador`, `desarrolladorNombre`, `desarrolladorResp`, `desarrolladorRespNombre`,
      `prioridad`, `estado`, `tipo`, `tipoNombre`, `empresa`, `empresaNombre`, `codigoTarea`,
      `fechaDesde`, `fechaHasta`. Implementado en `170421183-FORM_SCRIPTS.js`
      (`actualizarURLTareas`, `obtenerFiltrosTareasDesdeURL`, `limpiarFiltrosTareasDeURL`,
      `actualizarURLDesdeFiltrosTareas`) — los filtros iniciales de módulo
      (`codDesarrolladorFiltro`, etc.) se resuelven desde la URL al cargar el script, antes de que
      `FORM_ONLOAD.js` dispare el primer `recargarTareas()`, para que ese primer llamado ya use los
      valores restaurados (mismo orden de resolución que `filtrosActivos` en `misTicketsInterno`).
      `BTN_BUSCAR_FILTROS_CLICK.js` llama a `actualizarURLDesdeFiltrosTareas()` antes de
      `recargarTareas()` para persistir la selección vigente en la URL.
- [x] 8.8 Validación adicional pedida explícitamente (no existe en `misTicketsInterno`): si
      `_usuario.ES_ADMIN !== 1` y la URL trae cualquiera de los parámetros de filtro de tareas
      (alguien comparte un link con filtros, o los agrega a mano), se resetean con
      `limpiarFiltrosTareasDeURL()` antes de que se apliquen — un desarrollador normal no tiene
      ningún filtro disponible, así que no hay estado válido que restaurar para él.
- [x] 8.9 Actualizar `playwright/specs/misTareas.spec.js` (mismo archivo del punto 6.1) cubriendo
      además: recargar la página con filtros en la URL como admin restaura la selección visible
      (`.val()` y el texto `_JKSEARCH`) y el tablero filtrado; el mismo link con una sesión no-admin
      no aplica ningún filtro y la URL queda limpia.
      Agregados dos tests nuevos + helpers `abrirMisTareasConQuery`/`abrirMisTareasComoNoAdminConQuery`.
      Corrida junto con el resto de 6.1 (`npm test -- specs/misTareas.spec.js`): fallan por la misma
      razón de credenciales no-admin explicada en 6.1, no por un bug — pendientes de credenciales de
      admin real para validarse de punta a punta.
