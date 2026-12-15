## 1. Base de datos (procedimiento)

- [x] 1.1 Redactar el script `CREATE OR ALTER PROCEDURE PROC_GET_DASH_TICKETS_RESUMEN` agregando el
  campo de salida `PRESUPUESTOS_APROBADOS_MES` (misma lógica de conteo que
  `PROC_GET_DASH_PRESU_CLIENTE.PRESU_APROBADOS_MES`, sin tocar los campos existentes) en
  `db-scripts/dashboardTicketsCliente/pendientes/agregar-presupuestos-aprobados-dash-tickets-resumen.sql`,
  sin ejecutarlo contra la base, y verificar que el archivo quede en esa carpeta con el DDL completo.
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  aplicarlo. Una vez aplicado (por el agente vía `query_database` si está autorizado, o
  manualmente por el desarrollador tras confirmar), mover el archivo a
  `db-scripts/dashboardTicketsCliente/aplicados/<AAAAMMDD>-agregar-presupuestos-aprobados-dash-tickets-resumen.sql`.
  → Aplicado manualmente por el desarrollador; confirmado con `extract_ddl` que
  `PROC_GET_DASH_TICKETS_RESUMEN` ya devuelve `PRESUPUESTOS_APROBADOS_MES`. Archivo movido a
  `aplicados/20260917-agregar-presupuestos-aprobados-dash-tickets-resumen.sql`.

## 2. Webservice

- [x] 2.1 Tras confirmar que el script de 1.2 está aplicado, actualizar el webservice
  `getDashTicketsResumen` (tool MCP correspondiente para refrescar su definición desde el
  procedure) para que reconozca la columna de salida `PRESUPUESTOS_APROBADOS_MES`, y verificar con
  `consultar_webservice_por_nombre` que el nuevo campo aparece en su definición de salida.
  → El webservice (`COD_METODO_WEBSERVICE 170421`, tipo `DATASET_SQL`, SSQL
  `SELECT * FROM PROC_GET_DASH_TICKETS_RESUMEN(@P_COD_CLIENTE)`) no tiene un esquema de salida
  estático que refrescar -- `consultar_parametros_webservice` solo lista el parámetro de entrada
  `P_COD_CLIENTE`, sin metadata de columnas de salida. Verificado con `query_database` que el
  `SELECT *` real ya incluye `PRESUPUESTOS_APROBADOS_MES`; no hizo falta ninguna acción adicional
  sobre el webservice.

## 3. Formulario dashboardTicketsCliente — estructura

- [x] 3.1 `eliminar_control` sobre `CONTROL_FORM_1704214` ("Nuevo ticket") y verificar que ya no
  aparece en `form.json` tras compilar.
- [x] 3.2 `eliminar_control` sobre `CONTROL_FORM_1704244` ("Mis tickets") y `CONTROL_FORM_1704243`
  ("Facturas recientes") y verificar que ninguno de los dos aparece ya en `form.json`.
- [x] 3.3 `crear_control` para el nuevo bloque "Qué querés hacer" (tipo HTMLBOX,
  `COD_PROCESO_SIST_CONTROL_PADRE: 1704218`, `RESPONSIVE: col-12`) con el HTML adaptado del
  Componente 2 de referencia (4 cards, `row-cols-xl-4`, sin la card "Manuales de ayuda", hrefs reales
  a `/abm/ingreso_reclamo`, `/abm/misTickets`, `/abm/misFacturas`, `/abm/agendaEvento`) y verificar en
  `form.json` que el `TEXTO` contiene las 4 cards con los hrefs correctos.
  → El `<style>` del componente quedó embebido tal cual dentro del mismo HTMLBOX (como ya hacen
  ESTADISTICAS/Novedades, y como pidió el desarrollador tras confirmar que moverlo a
  `plantilla.css` no tomaba efecto en el navegador) — no en `plantilla.css`.
- [x] 3.4 `modificar_control` sobre `CONTROL_FORM_1704212` ("ESTADISTICAS") agregando la quinta card
  "Presupuestos aprobados" (id `stat_presupuestos_aprobados`) al `TEXTO` existente, y verificar en
  `form.json` que las 4 cards previas siguen intactas y la nueva aparece con su id.
- [x] 3.5 `compilar_y_previsualizar` del formulario, confirmar `exitoso: true`, y releer
  `form.json`/`form.html` en frío buscando los IDs puntuales (`CONTROL_FORM_1704212`, el nuevo
  control de accesos rápidos) para confirmar que el HTML renderizado es el esperado.
  → Ajustes de layout pedidos en vivo por el desarrollador tras ver el resultado real (no estaban en
  proposal/design originales, documentados en design.md - Decisions):
  - Se eliminó el `TABCONTAINER`/`TABPANEL` "Tickets recientes" (`1704215`/`1704218`); "Qué querés
    hacer" y "Presupuestos" quedaron sueltos a nivel raíz (`mover_control` + `eliminar_control`).
  - `RESPONSIVE` de "Qué querés hacer" → `col-12 col-xl-7 pe-xl-2`; de "Presupuestos" (`17042335`) →
    `col-12 col-xl-5 ps-xl-0` (misma altura, lado a lado desde `xl`).
  - Orden final a nivel raíz: Estadísticas → Novedades → Qué querés hacer → Presupuestos.
  - Grid de las 4 cards cambiado a `row-cols-1 row-cols-sm-2 row-cols-xxl-4` (se ven las 4 siempre:
    1/fila en mobile, 2x2 en anchos intermedios, 4 en una fila solo en `xxl`).
  - Estadísticas (`1704212`): grid cambiado a `row-cols-1 row-cols-sm-2 row-cols-md-3 row-cols-lg-4
    d-xl-flex flex-xl-nowrap justify-content-xl-between` (mismo patrón que `dashboardTicketsInterno`)
    para que las 5 cards entren en una sola línea desde `xl`.
  - `plantilla.css`: se acotó la regla `[data-nombre_control*="PANEL"] .card-body:not(...)` con
    `:not(.action-card .card-body)` -- `TABPANEL` matchea `*="PANEL"` por substring y le sacaba el
    padding top/bottom a las action-cards.
  - Recompilado y reverificado en frío (`form.html`/`obtener_estado_formulario`) tras cada ajuste.
  - Se sacó el `<p>Qué querés hacer</p>` de adentro del HTMLBOX de las cards y se creó un control
    HTMLBOX nuevo aparte (`170422534`, `col-12`) con `<p class="text-secondary ml-1">Qué querés
    hacer</p>` -- mismo patrón título+descripción ya usado en `abm/misTickets`
    (`CONTROL_FORM_1704286`: HTMLBOX `col-12` con `<p class="text-secondary ml-1">...</p>` debajo del
    título de la página).
  - Se agregó, con el mismo patrón, una descripción para el título de la página ("Bienvenido a
    JKmate Portal"): control HTMLBOX nuevo (`170422535`, `col-12`, ORDEN 2, justo debajo del título)
    con el texto "Gestioná tus tickets, presupuestos y facturas desde un mismo lugar." -- no estaba
    en la propuesta original, pedido en vivo por el desarrollador.
  - Orden final a nivel raíz: Título (1) → descripción del título (2) → Estadísticas (3) → Novedades
    (4) → descripción "Qué querés hacer" (5) → cards (6) → Presupuestos (7).
  - Nota aparte (no bloqueante, no introducida por este change): al releer `form.html` tras compilar
    se ve texto acentuado corrompido (`�`) tanto en controles nuevos como en texto viejo ya existente
    ("aprobación", "año", "día" del bloque Novedades) -- es un problema preexistente de cómo el VFS
    regenera el archivo físico, no del contenido: `obtener_estado_formulario` (fuente de verdad)
    devuelve el texto en UTF-8 correcto en todos los casos.
  - **Último pedido en vivo**: se eliminó por completo el panel "Presupuestos"
    (`CONTROL_FORM_17042335`, `eliminar_control`) y el bloque de cards volvió a `RESPONSIVE: col-12`
    (ya no comparte fila con nada). Esto contradice el Non-Goal original de la propuesta ("no se toca
    el panel Presupuestos") -- `proposal.md`/`design.md`/`specs/dashboardTicketsCliente/
    accesos-rapidos/spec.md` actualizados para reflejarlo. `playwright/specs/
    dashboardTicketsCliente.spec.js` actualizado (el test de Presupuestos ahora verifica que el panel
    NO existe).
  - **Tanda final de testing confirmada por el desarrollador**: 11/11 tests en verde
    (`dashboardTicketsCliente.spec.js` + `portalTicketsSidebar.spec.js`) contra la instancia real,
    reflejando todos los ajustes de layout de esta sesión (tab removido, col-12, orden final,
    remoción de Presupuestos).

## 4. Formulario dashboardTicketsCliente — eventos JS

- [x] 4.1 En `FORM_ONLOAD` (`170421167-FORM_ONLOAD.js`), quitar las llamadas `cargarTickets();`/
  `cargarFacturas();` y verificar que el archivo ya no las invoca.
- [x] 4.2 En `FORM_SCRIPTS` (`170421167-FORM_SCRIPTS.js`), comentar (con fecha + desarrollador, sin
  borrar, según convención del repo) `cargarTickets()`, `cargarFacturas()`, `verTicket()` y el
  listener `$(document).on("filtros:changed", ...)`, y verificar que el archivo sigue siendo JS
  válido tras el cambio.
- [x] 4.3 En `cargarEstadisticasDashboard()` (`FORM_SCRIPTS`), agregar la línea que setea
  `#stat_presupuestos_aprobados` desde `datos.PRESUPUESTOS_APROBADOS_MES` y verificar que el valor se
  pinta al recargar el formulario, una vez aplicados el script de BD (tarea 1.2) y el webservice
  actualizado (tarea 2.1).
  → Código agregado y BD/webservice ya confirmados (1.2/2.1). Falta la verificación visual en vivo
  (se hace junto con 7.3/7.4).

## 5. Sidebar del Portal de Tickets

- [x] 5.1 Confirmar contra el CSS/webfont real de íconos del sidebar si existe una clase
  `icon-calendar*` específica para "Mi agenda"; si no se encuentra evidencia de una mejor, usar
  `icon-calendar-days` como fallback razonable (ver design.md - Open Questions).
  → No se encontró ninguna clase `icon-calendar*` en `plantilla.css`/`plantilla.js`; se usó el
  fallback `icon-calendar-days` (mismo criterio ya aceptado por `ba-sidebar-dashboards-portal-tickets`).
- [x] 5.2 Editar `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()`, agregando el link "Mi agenda" → `/abm/agendaEvento` dentro del
  `<li class="nav-item sidebar-item">` existente (líneas ~177-192), sin condicional
  `esAdmin`/`!esAdmin`, ubicado después del link "Mis tickets", y verificar el diff resultante.
- [x] 5.3 Si la plantilla requiere un paso de compilación propio, ejecutarlo y verificar (mismo
  protocolo que `compilar_y_previsualizar` para formularios); si no lo requiere, verificar
  manualmente en el navegador que el ítem "Mi agenda" aparece tanto para un usuario admin como para
  un usuario cliente. `Plantillas/` no tiene tool MCP de compilación (edición directa de archivo).
  → Verificado contra la instancia real vía Playwright (`portalTicketsSidebar.spec.js`): el ítem
  aparece y navega a `/abm/agendaEvento` tanto en sesión admin como en sesión cliente.

## 6. Dependencias

- [x] 6.1 Confirmar que no hace falta declarar ninguna dependencia nueva en
  `dependencias/dependencias.json` de `dashboardTicketsCliente` (los 4 destinos son rutas de
  formularios, no webservices/browsers/reportes a linkear), dejando constancia de esta verificación.
  → Confirmado: los 4 destinos (`/abm/ingreso_reclamo`, `/abm/misTickets`, `/abm/misFacturas`,
  `/abm/agendaEvento`) son rutas de formularios navegadas por `<a href>`/`window.location.href`, no
  invocaciones de `WebserviceJKMT`/`BrowsersJKMT`/`ReportesJKMT`; no requieren entrada en
  `dependencias/dependencias.json`.

## 7. Testing

Testing automatizado (Playwright):
- [x] 7.1 Crear/actualizar `playwright/specs/dashboardTicketsCliente.spec.js` cubriendo: cada una de
  las 4 cards del bloque "Qué querés hacer" navega a su ruta correcta (`/abm/ingreso_reclamo`,
  `/abm/misTickets`, `/abm/misFacturas`, `/abm/agendaEvento`), el botón "Nuevo ticket" suelto ya no
  existe, los paneles "Mis tickets"/"Facturas recientes" ya no existen, el panel "Presupuestos" y el
  bloque "Novedades" siguen presentes sin cambios, y la card "Presupuestos aprobados" muestra un
  valor tras cargar el dashboard.
  → 7/7 tests en verde contra la instancia real (login del Portal de Tickets cliente vía
  `/abm/loginAtencionTickets`, incluyendo el modal de selección de cliente para el usuario
  PRUEBASTICKET -- se extendió `playwright/helpers/login.js` para soportar ese flujo de login
  alternativo).
- [x] 7.2 Agregar (o confirmar si ya existe) un caso de Playwright para el sidebar del Portal de
  Tickets verificando que el ítem "Mi agenda" aparece tanto logueado como admin como logueado como
  cliente.
  → Agregados 2 tests nuevos en `playwright/specs/portalTicketsSidebar.spec.js` (admin y cliente).
  Los 4 tests del archivo pasan en verde -- el fix de credenciales/login del portal cliente también
  destrabó el test "no-admin" preexistente de ese archivo, que antes se skippeaba.

Testing con Claude in Chrome (complemento, no reemplaza Playwright):
- [x] 7.3 Antes de fijar los specs de 7.1/7.2, explorar interactivamente el dashboard y el sidebar en
  la instancia real para validar el flujo (clicks de las 4 cards, aparición del ítem de sidebar)
  antes de escribirlo como test versionado.
  → Claude in Chrome no estaba disponible en esta sesión; se hizo el equivalente con un script
  Playwright ad-hoc (login real + capturas) contra la instancia real antes de fijar los specs, que
  fue lo que permitió detectar y corregir el login/selectores del portal cliente y el problema real
  de CSS reportado por el desarrollador.

Verificación manual:
- [x] 7.4 Confirmar visualmente (con captura) que el layout responsive de las 4 cards y de la nueva
  card de estadísticas se ve correctamente en mobile/tablet/desktop, ya que el spacing/breakpoints de
  Bootstrap no son verificables de forma confiable por Playwright.
  → Confirmado con capturas reales (390px/820px/1440px): 5 cards de estadísticas en una sola línea
  en desktop (3+2 en tablet, apiladas en mobile, comportamiento responsive esperado), bloque "Qué
  querés hacer" con padding e íconos correctos y sin pisar otros íconos de la página (sidebar,
  Novedades) tras acotar el CSS a `.action-card`.
