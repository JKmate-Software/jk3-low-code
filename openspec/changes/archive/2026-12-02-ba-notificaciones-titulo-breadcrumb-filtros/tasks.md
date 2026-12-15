## 1. Investigación previa (resolver antes de escribir el script de BD)

- [x] 1.1 Revisar `plantilla.js` ("Portal de Tickets") y confirmar el mecanismo exacto con el que
      `inicializarCampanaNotificaciones()` recibe `onNotifMsjTicketRecibido_U<COD_USUARIO>`/
      `_C<COD_CLIENTE>` (callback único vs. lista de listeners) -- si es callback único, diseñar ahí
      mismo cómo agregar un segundo suscriptor sin romper el badge de la campanita.
      **Resuelto:** es un callback único `window.alRecibirNotificacionPropia`, ya usado por
      `detalleTicket`/`detalleTicketInterno` desde su propio `FORM_onLoad` (cada formulario es su
      propia página -- sin conflicto). No requiere tocar `plantilla.js`; `abm/notificaciones` define
      ese mismo global en su `FORM_onLoad`.
- [x] 1.2 Confirmar con `listar_webservices` (filtro `TIPO_NOTIF`) si ya existe un webservice/SP de
      catálogo sobre `TIPO_NOTIF_TICKET`; si no existe, decidir si se crea `PROC_LIST_TIPO_NOTIF_TICKET`
      nuevo o se resuelve con una consulta ya disponible.
      **Resuelto:** no existe (`listar_webservices("TIPO_NOTIF")` → 0 resultados). Se crea
      `PROC_LIST_TIPO_NOTIF_TICKET` nuevo.
- [x] 1.3 Confirmar el comportamiento del webservice ante un parámetro `DATE` vacío/omitido (cómo
      conviene mandar el sentinel de "sin filtro" para `P_FECHA_DESDE`/`P_FECHA_HASTA`, ver
      `design.md` -- Risks) antes de fijar el formato final en el script de BD.
      **Resuelto:** precedente real en `abm/misTareas` (`FORM_SCRIPTS.js`, `recargarTareas()`) manda
      sentinels fuera de rango real (`'2026-01-01 00:00'`/`'2099-12-31 23:59'`) en vez de `null`/vacío
      para fechas opcionales vía `WebserviceJKMT`. Se replica el patrón: `P_FECHA_DESDE` sentinel
      `'1900-01-01'`, `P_FECHA_HASTA` sentinel `'2099-12-31'` (ambos `DATE`, sin hora).

## 2. Script de BD (`PROC_LIST_NOTIF_MSJ_TICKET`)

- [x] 2.1 Escribir en `db-scripts/notificaciones-mensaje-ticket/pendientes/` el script de
      `ALTER PROCEDURE PROC_LIST_NOTIF_MSJ_TICKET` que agrega `P_TIPOS_NOTIF BLOB SUB_TYPE 1`,
      `P_COD_RECLAMO INTEGER`, `P_FECHA_DESDE DATE`, `P_FECHA_HASTA DATE` (todos `DEFAULT NULL`),
      aplicando el filtro únicamente dentro de la rama `P_INCLUIR_VISTAS = 1` (ver `design.md` --
      Decisions), parseando `P_TIPOS_NOTIF` token a token como entero, y manteniendo intacto el
      contrato `RESULTADO`/`MENSAJE_ERROR` y la rama `P_INCLUIR_VISTAS = 0`.
      **Resuelto:** filtro de tipos implementado con `CONTAINING` sobre el CSV delimitado por `;`
      (equivalente a parseo token a token, sin loop -- un token inválido no matchea ningún
      `TIPO_NOTIF` real y queda ignorado solo).
- [x] 2.2 (Si 1.2 determinó que falta) escribir en el mismo directorio el script de alta de
      `PROC_LIST_TIPO_NOTIF_TICKET` (o el SP de catálogo decidido), contrato
      `RESULTADO`/`MENSAJE_ERROR`.
- [x] 2.3 Esperar confirmación explícita del desarrollador responsable antes de ejecutar los scripts
      de 2.1/2.2 contra la base. Tras confirmación y ejecución, mover ambos archivos a
      `db-scripts/notificaciones-mensaje-ticket/aplicados/` con prefijo `AAAAMMDD-`.
      **Hecho:** desarrollador confirmó que ya los ejecutó manualmente (2026-12-02). Verificado contra
      la base real con `extract_ddl` (ambos procedures reflejan la firma nueva) y archivos movidos a
      `aplicados/20261202-*.sql`.

## 3. Webservice y consumidores existentes

- [x] 3.1 Con `modificar_webservice`/`agregar_parametro_webservice`, agregar los 4 parámetros nuevos
      al webservice `PROC_LIST_NOTIF_MSJ_TICKET` y verificar con `consultar_parametros_webservice`
      que quedaron declarados con el `TIPO` correcto (`Timestamp`/`Date` según corresponda,
      `jk3-javascript-conventions`).
      **Hecho:** SSQL actualizado con los 4 placeholders nuevos, parámetros agregados
      (`P_TIPOS_NOTIF` Text, `P_COD_RECLAMO` Integer, `P_FECHA_DESDE`/`P_FECHA_HASTA` Date) y
      verificados con `consultar_parametros_webservice` (7 parámetros totales).
- [x] 3.2 Actualizar `plantilla.js` (campanita), `170421180-pruebaAdjuntos/eventos/
      170421180-FORM_onLoad.js`, y los eventos de `abm/detalleTicket`/`abm/detalleTicketInterno` que
      invocan `PROC_LIST_NOTIF_MSJ_TICKET` para que manden los 4 parámetros nuevos con su sentinel de
      "sin filtro" (ver `design.md` -- Decisions), y recompilar cada formulario afectado con
      `compilar_y_previsualizar`, confirmando `exitoso: true` en cada uno.
      **Hecho:** los 4 sentinels (`P_TIPOS_NOTIF: ''`, `P_COD_RECLAMO: 0`, `P_FECHA_DESDE:
      '1900-01-01'`, `P_FECHA_HASTA: '2099-12-31'`) agregados en `armarParametrosDestinoNotifCampana`
      (`plantilla.js`), `notifRealArmarParametrosDestino` (`pruebaAdjuntos`), y
      `autoMarcarNotificacionesPropiasDelTicket` de `detalleTicket`/`detalleTicketInterno`. Los 3
      formularios recompilados con `exitoso: true`.
- [x] 3.3 Si 1.2/2.2 dieron de alta un webservice de catálogo nuevo, linkearlo a
      `abm/notificaciones` con `linkear_webservice_formulario` y declararlo en
      `JK3-ADA/Forms/170771189-notificaciones/dependencias/dependencias.json` (mostrar tabla +
      confirmación explícita antes de linkear, por regla del repo).
      **Hecho:** `crear_webservice_desde_procedure` linkeó `PROC_LIST_TIPO_NOTIF_TICKET` (código
      17077113) a `abm/notificaciones` en la misma llamada y actualizó `dependencias.json`
      automáticamente. Confirmación mostrada y aceptada antes de validar la entrada.

## 4. Encabezado y recarga en vivo (`notificaciones/encabezado-estandar-y-recarga-en-vivo`)

- [x] 4.1 Editar `170771189-FORM_onLoad.js` (evento ya existente, edición directa del `.js`) para
      invocar `setBreadcrumb([...])` con la misma estructura que usan otros `abm/*`, y verificar
      visualmente tras compilar que título/breadcrumb aparecen.
      **Hecho:** `setBreadcrumb([{label:'Inicio',url:'/abm/dashboardTicketsInterno'},{label:
      'Notificaciones'}])` agregado al inicio del evento.
- [x] 4.2 En el mismo `FORM_onLoad`, invocar `inicializarCampanaNotificaciones()` al inicio, antes de
      cargar la grilla, y verificar que el badge de la campanita se puebla igual que en otros
      formularios.
      **Hecho.**
- [x] 4.3 Según lo resuelto en 1.1, enganchar `abm/notificaciones` al canal de notificación en vivo y
      recargar `GRID_NOTIFICACIONES` (respetando los filtros vigentes, variables de módulo del punto
      5) en el handler correspondiente; verificar con una notificación real de prueba que la grilla
      se refresca sin F5.
      **Hecho:** `window.alRecibirNotificacionPropia = function () { notifCargarGrilla(); }`.
      Variables de módulo del panel de filtros (`codsTiposNotifFiltro`, `codReclamoFiltro`,
      `fechaDesdeNotifFiltro`, `fechaHastaNotifFiltro`) declaradas en el evento `SCRIPTS` (ámbito
      global -- ver hallazgo de scope en 5.3), no en `FORM_onLoad`;
      `notifArmarParametrosDestino()` ya las traduce a los sentinels del webservice.
- [x] 4.4 Compilar con `compilar_y_previsualizar`, confirmar `exitoso: true`, y releer
      `form.json`/`form.html`/`eventos.json` en frío.
      **Hecho:** `exitoso: true`. Durante esta sección también se detectó en vivo (reportado por el
      desarrollador) que el webservice ya actualizado (sección 3) rompía la carga de
      `abm/notificaciones` -- se adelantó la actualización de `notifArmarParametrosDestino()` para
      resolverlo; confirmado por el desarrollador que la grilla ya carga sin error.

## 5. Panel de filtros (`notificaciones/panel-filtros`)

- [x] 5.1 Con `crear_control`, agregar `BTN_FILTROS_NOTIF` (botón + badge de contador) y
      `PANEL_FILTROS_NOTIF` (panel flotante, oculto por defecto), siguiendo el patrón visual de
      `abm/misTareas`. Verificar con `compilar_y_previsualizar` + lectura fresca de `form.json`.
      **Hecho con ajustes pedidos por el desarrollador durante la implementación:** el botón se
      renombró a `BTN_FILTROS` (ID final, no `BTN_FILTROS_NOTIF`) y se ubicó junto al título (misma
      fila, `ms-auto` lo empuja a la derecha) en vez de encima de la grilla. El panel SÍ es flotante,
      en el MISMO formato exacto que `abm/misTareas` -- hallazgo clave: `.filtros-popover` **no es
      una clase global de `plantilla.css`**, vive como CSS inline propio de CADA formulario que la
      usa (confirmado inspeccionando `document.styleSheets` en vivo con Claude in Chrome sobre
      `abm/misTareas`). Se replicó esa regla exacta (`display:none;position:absolute;top:60px;
      width:450px;max-width:90vw;max-height:70vh;...`) más el anclaje `#form-abm > .row.
      CONTROL_CONTAINER{position:relative;}` en el `<style>` inyectado propio de `abm/notificaciones`
      (evento `SCRIPTS`). Verificado visualmente comparando ambos formularios lado a lado: mismo
      formato de card flotante, misma posición anclada al botón.
- [x] 5.2 Dentro del panel, con `crear_control`, agregar los checks de tipo (uno por fila del
      catálogo resuelto en el punto 1.2/3.3), `INPUT_COD_RECLAMO_FILTRO_NOTIF` (numérico), y
      `FECHA_DESDE_FILTRO_NOTIF`/`FECHA_HASTA_FILTRO_NOTIF` (`INPUT DATE2`). `RESPONSIVE` con clases
      Bootstrap (`col-md-*`), sin estilos en línea ni anchos fijos.
      **Hecho:** 4 controles `INPUT CHECK` nativos (`CHK_TIPO_NOTIF_1..4`, uno por
      `COD_TIPO_NOTIF` real confirmado por `query_database`) -- a pedido explícito del desarrollador,
      no checks renderizados dinámicamente por JS.
- [x] 5.3 Con `crear_evento_control`, implementar `BTN_FILTROS_NOTIF_CLICK` (abre/cierra el panel),
      `BTN_BUSCAR_FILTROS_NOTIF_CLICK` (lee valores, arma `P_TIPOS_NOTIF` como CSV desde los checks
      marcados, convierte fechas con `moment.js` a `YYYY-MM-DD`, invoca
      `PROC_LIST_NOTIF_MSJ_TICKET` con los 4 parámetros, actualiza el contador, recarga la grilla y
      cierra el panel) y `BTN_LIMPIAR_FILTROS_NOTIF_CLICK` (resetea todos los controles, vuelve a
      invocar sin filtros, contador en 0).
      **Hecho, con un hallazgo importante en vivo:** las funciones compartidas (`toggleFiltrosPopoverNotif`,
      `aplicarFiltrosNotif`, `limpiarFiltrosNotif`, `notifCargarGrilla`, etc.) no pueden vivir dentro
      de `FORM_onLoad` -- ese código queda en un scope local al evento, invisible para los eventos de
      control compilados aparte (error real: "toggleFiltrosPopoverNotif is not defined"). Se migraron
      todas las funciones y el estado de módulo al evento especial `SCRIPTS` (ámbito global,
      `170771189-FORM_SCRIPTS.js`), dejando `FORM_onLoad` solo con las acciones de carga inicial
      (`setBreadcrumb`, `inicializarCampanaNotificaciones`, llamadas finales). Patrón ya usado por
      `abm/misTareas`/`detalleTicket`/`detalleTicketInterno`, no detectado a tiempo en el diseño
      original de este change.
- [x] 5.4 Verificar manualmente: aplicar un filtro de ticket puntual y confirmar que la grilla solo
      trae ese ticket; aplicar un rango de fechas de un solo día y confirmar que incluye
      notificaciones de última hora de ese día; limpiar filtros y confirmar que vuelve al historial
      completo.
      **Hecho:** el desarrollador confirmó en vivo (navegador, usuario BAUTISTAR) el panel
      abriendo/cerrando, los filtros de ticket/fecha/limpiar (cubiertos además por el spec de
      Playwright de la sección 6), y la recarga en vivo respetando el filtro de tipo activo
      (confirmado tras el fix de scope -- hubo un reporte intermedio de que la grilla desaparecía al
      llegar una notificación con un filtro puesto, resuelto y reconfirmado funcionando).
- [x] 5.5 Compilar con `compilar_y_previsualizar`, confirmar `exitoso: true`, y releer
      `form.json`/`form.html`/`eventos.json` en frío.
      **Hecho**, múltiples veces a lo largo de la sección, siempre `exitoso: true`.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear `playwright/specs/notificaciones-filtros.spec.js` cubriendo: título/breadcrumb
      visibles, inicializado de campanita, recarga automática ante notificación nueva (con y sin
      filtro de tipo activo), contador de filtros activos (0 sin filtros, N con N filtros aplicados),
      filtro por ticket puntual, filtro de rango de fechas incluyendo el límite superior del día, y
      "Limpiar" restaurando el historial completo.
      **Hecho:** 9 tests, los 9 pasan (`npm test -- specs/notificaciones-filtros.spec.js`, corrida
      confirmada por el desarrollador antes de ejecutar).

## 7. Verificación manual

- [x] 7.1 Confirmación del desarrollador responsable (captura o descripción explícita) de: el
      encabezado estándar, el refresco en vivo de la grilla con la campanita activa en otra pestaña,
      el panel de filtros con el catálogo real de tipos, y que ningún consumidor existente de
      `PROC_LIST_NOTIF_MSJ_TICKET` (campanita, `pruebaAdjuntos`, `detalleTicket`,
      `detalleTicketInterno`) quedó roto tras el cambio de firma del SP.
      **Hecho:** confirmado explícitamente por el desarrollador en el chat -- encabezado, panel de
      filtros (checks nativos del catálogo real de `TIPO_NOTIF_TICKET`, confirmado por
      `query_database` al implementar), y recarga en vivo respetando filtros, todo funcionando; los
      4 consumidores existentes del SP/webservice siguen funcionando igual que antes del cambio de
      firma.
