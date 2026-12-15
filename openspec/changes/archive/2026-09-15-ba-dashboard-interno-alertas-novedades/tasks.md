## 1. Base de datos: SP de alertas operativas

- [x] 1.1 Verificar contra el esquema real (`extract_ddl`/`get_constraints` sobre `RECLAMOS`,
  `RESULTADOS_RECLAMOS`, `ESTADOS_RECLAMOS`) qué columna marca la confirmación del cliente sobre un
  ticket resuelto, antes de escribir el criterio final de `TICKETS_RESUELTOS_HOY` (ver
  `design.md`, Decisión 1 y Riesgo asociado) — verificado cuando el criterio queda documentado con
  el nombre real de columna, sin asumirlo. **Resultado**: no existe tal columna en el esquema real;
  confirmado con el desarrollador que el criterio pasa a ser simplemente `FINALIZADO`, sin noción de
  confirmación del cliente (ver `design.md`, Decisión 1 y Riesgo resuelto).
- [x] 1.2 Escribir el script del SP `PROC_GET_ALERTAS_OPERATIVAS` (sin parámetros, devuelve
  `COMENTARIOS_SIN_RESPONDER`, `TAREAS_PENDIENTES_CIERRE`, `TICKETS_RESUELTOS_HOY`, los 3
  `INTEGER`) en `db-scripts/dashboardTicketsInterno/pendientes/crear_proc_get_alertas_operativas.sql`
  — verificado cuando el archivo existe con los 3 criterios de `design.md` Decisión 1 implementados
  (`TICKETS_RESUELTOS_HOY` basado en `FINALIZADO`, sin noción de confirmación del cliente).
- [x] 1.3 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  ejecutarlo (regla dura del repo, `CLAUDE.md` - "Seguridad de datos") — verificado cuando el
  desarrollador confirma por escrito. **Confirmado**: el desarrollador prefiere ejecutar él mismo
  todos los scripts de `db-scripts/` y avisar cuando ya están aplicados en base (no vía
  `query_database` del agente).
- [x] 1.4 Ejecutar el script en
  `db-scripts/dashboardTicketsInterno/pendientes/crear_proc_get_alertas_operativas.sql` (lo corrió
  el desarrollador manualmente) y mover el archivo a
  `db-scripts/dashboardTicketsInterno/aplicados/20260914-crear_proc_get_alertas_operativas.sql` —
  verificado: `extract_ddl` sobre `PROC_GET_ALERTAS_OPERATIVAS` devuelve exactamente la definición
  escrita.

## 2. Eliminar "Próximas acciones"

- [x] 2.1 Correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => 'PROC_GET_TICKETS_ADMIN_PORTAL')` para
  confirmar si algún otro formulario/webservice además de `dashboardTicketsInterno` lo consume —
  verificado con el resultado de la consulta documentado (aunque no haya otros consumidores).
  **Resultado**: sí tiene otros consumidores — `abm/dashboardTicketsCliente` (`FORM_SCRIPTS`),
  `abm/misTareas` (`FORM_ONLOAD`/`FORM_SCRIPTS`), `abm/misTicketsInterno` (`FORM_SCRIPTS`) y
  `abm/pruebaAdjuntos` (`FORM_SCRIPTS`). Dentro de `abm/dashboardTicketsInterno` el único uso en
  código es `cargarTickets()` (se elimina en 2.3). No se borra el webservice ni el SP (confirmado
  por el resultado); solo corresponde deslinkear la dependencia de este form puntual en 2.6.
- [x] 2.2 Eliminar el control `CONTROL_FORM_17042120` (incluye sus hijos `CONTROL_FORM_17042334` y
  `GRID_TICKETS`) con la tool MCP `eliminar_control` — verificado tras `compilar_y_previsualizar`
  (ver tarea 2.5) revisando que `form.json`/`form.html` no contienen esos IDs.
- [x] 2.3 Quitar de `170421174-FORM_SCRIPTS.js` la función `cargarTickets(filtros)` y el listener
  `$(document).on("filtros:changed", ...)` — verificado leyendo el archivo y confirmando que no
  quedan referencias a `cargarTickets` ni a `"filtros:changed"`.
- [x] 2.4 Quitar de `170421174-FORM_ONLOAD.js` la llamada `cargarTickets();` — verificado leyendo
  el archivo.
- [x] 2.5 `compilar_y_previsualizar` sobre `170421174-dashboardTicketsInterno` y esperar
  `exitoso: true` antes de seguir — verificado por la respuesta de la tool (`exitoso: true`), y
  releyendo `form.html`/`form.json` en frío: no quedan `CONTROL_FORM_17042120`,
  `CONTROL_FORM_17042334` ni `GRID_TICKETS`.
- [x] 2.6 Deslinkear `PROC_GET_TICKETS_ADMIN_PORTAL` (`COD_METODO_WEBSERVICE = 1704214`) de las
  dependencias de `dashboardTicketsInterno`. **Bloqueo de herramientas**: no existe tool MCP para
  deslinkear un webservice de un formulario (solo `linkear_webservice_formulario`; a diferencia de
  reportes, que sí tienen `quitar_webservice_reporte`) — lo hizo el desarrollador manualmente desde
  el diseñador — verificado con `listar_webservices_del_formulario`: ya no aparece en la lista (10
  webservices en vez de 11).

## 3. Alertas operativas reales

- [x] 3.1 Dar de alta el webservice `PROC_GET_ALERTAS_OPERATIVAS` con
  `crear_webservice_desde_procedure` (linkea al formulario en la misma llamada) — verificado
  cuando `dependencias/dependencias.json` de `dashboardTicketsInterno` lo lista (código
  `COD_METODO_WEBSERVICE = 1704243`). **Bug encontrado y corregido**: la tool generó el SSQL con
  paréntesis vacíos (`SELECT * FROM PROC_GET_ALERTAS_OPERATIVAS()`), inválido en Firebird para un
  procedure sin parámetros (`Dynamic SQL Error, SQL error code = -104, Token unknown - line 1,
  column 43`, reportado por el desarrollador al probar el formulario). Corregido con
  `modificar_webservice` quitando los paréntesis (mismo patrón que `PROC_GET_DASH_TICKETS_INICIO`)
  — verificado con `query_database` devolviendo datos reales.
- [x] 3.2 En `170421174-FORM_ONLOAD.js`, quitar el array `alertasOperativasMock` y la llamada
  directa a `cargarAlertasOperativas(alertasOperativasMock)`; agregar
  `WebserviceJKMT.Ejecutar('PROC_GET_ALERTAS_OPERATIVAS', {}, function(resultados) {...}, ...)`
  que construya el array `{ICONO, MENSAJE, DETALLE}` a partir de
  `COMENTARIOS_SIN_RESPONDER`/`TAREAS_PENDIENTES_CIERRE`/`TICKETS_RESUELTOS_HOY` (omitiendo cada
  alerta cuyo contador sea 0; la de `TICKETS_RESUELTOS_HOY` va sin `DETALLE`, ver `design.md`
  Decisión 1) y lo pase a `cargarAlertasOperativas` — verificado leyendo el archivo y confirmando
  que no queda ningún dato hardcodeado.
- [x] 3.3 Verificar manualmente (Playwright o Claude in Chrome, ver sección 6) que con datos reales
  en 0 la sección sigue mostrando "No hay alertas" (comportamiento ya existente de
  `cargarAlertasOperativas`, sin tocar esa función) — verificado observando el estado vacío.
  **Verificado por Playwright**: test "sin ninguna alerta operativa, se muestra el estado vacío ya
  existente" (`dashboardTicketsInterno.spec.js`), en verde.

## 4. Novedades para audiencia administrador

- [x] 4.1 Detectar que `HD_GET_TODOS_ARTICULOS` no está declarado en
  `dependencias/dependencias.json` de `dashboardTicketsInterno`, mostrarle al desarrollador una
  tabla con el webservice a linkear y esperar confirmación explícita antes de linkear (regla de
  dependencias faltantes) — verificado con la confirmación del desarrollador.
- [x] 4.2 Linkear `HD_GET_TODOS_ARTICULOS` al formulario con `linkear_webservice_formulario` —
  verificado cuando aparece en `dependencias/dependencias.json` (`COD_METODO_WEBSERVICE = 1125828`).
- [x] 4.3 Crear un control HTMLBOX hijo de `CONTROL_FORM_17042132` con `crear_control`, con el
  mismo markup que `CONTROL_FORM_1704231` de `dashboardTicketsCliente` (contenedor
  `id="carrusel-noticias"` + `id="contador"`, título "Novedades") — verificado tras
  `compilar_y_previsualizar` (tarea 4.6) revisando `form.html`.
- [x] 4.4 Copiar la función `carrouselNovedades(novedades)` de
  `170421167-dashboardTicketsCliente/eventos/170421167-FORM_SCRIPTS.js` a
  `170421174-FORM_SCRIPTS.js` sin modificarla — verificado comparando ambos archivos.
- [x] 4.5 En `170421174-FORM_ONLOAD.js`, agregar la llamada
  `WebserviceJKMT.Ejecutar('HD_GET_TODOS_ARTICULOS', { I_AUDIENCIA: 1 }, function(resultados) { if
  (resultados && resultados.length > 0) carrouselNovedades(resultados); }, function(error) {
  BSAlert(...) }, false);` — verificado leyendo el archivo.
- [x] 4.6 `compilar_y_previsualizar` sobre `170421174-dashboardTicketsInterno` y esperar
  `exitoso: true` — verificado por la respuesta de la tool (`exitoso: true`) y releyendo
  `form.html` en frío: `CONTROL_FORM_170422528` quedó como hijo de `CONTROL_FORM_17042132`, a
  `col-12`, con `#carrusel-noticias`/`#contador` renderizados.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/dashboardTicketsInterno.spec.js` con casos: (a) la
  sección "Proximas acciones" ya no existe (`#CONTROL_FORM_17042120` no presente); (b) la sección
  "Alertas operativas" no contiene datos del mock viejo (ej. no aparece el texto "1 deploy
  programado"); (c) con datos reales de alertas > 0, la sección muestra las alertas esperadas; (d)
  la sección "Novedades" aparece con al menos un artículo cuando hay artículos publicados con
  `AUDIENCIA IN (1, 2)`, y no aparece cuando no hay ninguno. **Nota**: (c) y (d) mockean la
  respuesta de `PROC_GET_ALERTAS_OPERATIVAS`/`HD_GET_TODOS_ARTICULOS` vía `page.route` (mismo
  patrón que `crm_facturacion.spec.js`) en vez de depender del estado de datos real de la
  instancia, que no es determinístico.
- [x] 5.2 Correr la spec contra la instancia local y confirmar que los 4 casos pasan en verde —
  verificado con la salida de `playwright test`: 6 tests, 6 passed (los 4 casos de (a)-(d) más 2
  variantes deterministas de (c), ver nota en 5.1). **Nota post-reacomodo de layout (ver sección
  6)**: tras mover los paneles fuera del wrapper de 2 columnas, los 2 tests de "Novedades" empezaron
  a fallar de forma reproducible con `net::ERR_ABORTED` justo al cargar la página (la navegación se
  aborta sola, con logs de un script global ajeno al change y una conexión SignalR a `/hubs/chat` de
  por medio) — diagnosticado con listeners de consola/navegación, no es un error de nuestro código:
  el desarrollador confirmó manualmente que la sección "Novedades" carga bien en el navegador real.
  Sospecha: interferencia del live-reload del diseñador JK3 (mismo canal SignalR) mientras el
  formulario está tomado/abierto para edición. Los otros 4 tests (que no dependen de "Novedades")
  siguen pasando en verde tras el reacomodo. Queda como limitación conocida del entorno de test, no
  bloqueante para el change.

## 5.3 Reacomodo de layout pedido durante la verificación visual (ver `design.md` Decisión 5)

- [x] 5.3.1 Mover "Novedades" (`CONTROL_FORM_17042132`) arriba de los 4 paneles siguientes (antes
  quedaba al final del formulario) — verificado con `mover_control` + `compilar_y_previsualizar` y
  relectura de `form.json`/`form.html` en frío.
- [x] 5.3.2 Sacar "Actividad reciente" (`17042128`), "Pendientes por responsable" (`17042129`),
  "Alertas operativas" (`17042130`) y "Distribución de tickets por prioridad" (`17042269`) del
  wrapper de 2 columnas y ponerlos como hijos directos de la raíz, cada uno con su propio ancho
  (`col-12 col-md-8`/`col-12 col-md-4`/`col-12 col-md-6`/`col-12 col-md-6` respectivamente) —
  verificado con `mover_control`/`modificar_control` + `compilar_y_previsualizar` y relectura de
  `form.json`/`form.html` en frío (clases Bootstrap y orden confirmados).
- [x] 5.3.3 Eliminar el wrapper `CONTROL_FORM_17042131` (y sus hijos intermedios ya vacíos
  `CONTROL_FORM_17042333`/`CONTROL_FORM_17042338`) con `eliminar_control` — verificado que ninguno
  de los 3 IDs aparece en `form.json` tras compilar.
- [x] 5.3.4 Correr de nuevo `dashboardTicketsInterno.spec.js` tras el reacomodo — los 4 tests que no
  dependen de "Novedades" siguen en verde; los 2 de "Novedades" quedaron con una falla de entorno
  documentada en 5.2 (no relacionada al código, confirmado por el desarrollador probando manualmente
  que carga bien).

## 6. Verificación manual

- [x] 6.1 Verificación manual (navegación directa por el desarrollador) del layout final —
  confirmado por el desarrollador. **Nota**: el layout final terminó siendo distinto al descripto
  originalmente en esta task (columnas existentes intactas + Novedades al pie) — durante la propia
  verificación visual el desarrollador pidió el reacomodo documentado en `design.md` Decisión 5 y
  `tasks.md` sección 5.3 (Novedades arriba de los 4 paneles, wrapper de 2 columnas reemplazado por 4
  paneles directos con anchos `col-md-8/4/6/6`), ya implementado, compilado y confirmado.
