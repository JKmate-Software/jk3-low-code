# Tasks

## 1. Fuente de eventos y recarga al navegar (`eventos/170421186-FORM_SCRIPTS.js`)

- [x] 1.1 Reemplazar `pintarEventos` por una funciÃƒÂ³n pura que mapea las filas de
  `PROC_GET_EVTOS_X_USUARIO`/`PROC_GET_EVTOS_X_USU_CLIENTE` al array de eventos (mismo tÃƒÂ­tulo, color y
  `extendedProps` que hoy), y quitar `obtenerRangoFechas`; verificar leyendo el archivo que no queda
  ninguna referencia a `removeAllEvents`/`addEventSource`/`obtenerRangoFechas`
- [x] 1.2 Agregar al constructor de `FullCalendar.Calendar` la opciÃƒÂ³n
  `events: function(fetchInfo, successCallback, failureCallback)` con el rango
  `fetchInfo.start`/`fetchInfo.end Ã¢Ë†â€™ 1 dÃƒÂ­a` (`AAAA-MM-DD`), la rama cliente/interno por `_es_cliente`,
  `successCallback([])` sin agenda seleccionada, y `BSAlert` + `failureCallback` en error (design.md
  Ã‚Â§1); verificar que el archivo guarda sin error del VFS
- [x] 1.3 Convertir `cargarEventos()` en `calendar.refetchEvents()` manteniendo
  `window.cargarEventos = cargarEventos` (design.md Ã‚Â§2); verificar que `GRIDAGENDAS_SELECCIONFILA.js`
  no requiere cambios
- [x] 1.4 Quitar la opciÃƒÂ³n `datesSet` y agregar `datesRender` que actualiza `#dia_actual` (mes y aÃƒÂ±o en
  Mensual/Semanal, dÃƒÂ­a largo en Diario, sobre `info.view.currentStart`), y sacar la actualizaciÃƒÂ³n de
  `#dia_actual` de los handlers de `linkAnterior`/`linkSiguiente` (design.md Ã‚Â§3); verificar leyendo el
  archivo que `datesSet` ya no aparece

## 2. CompilaciÃƒÂ³n y verificaciÃƒÂ³n

- [x] 2.1 Llamar `compilar_y_previsualizar` para `170421186`, esperar `exitoso: true` y verificar en
  frÃƒÂ­o (releer `form.html`) que el bloque de `FORM_SCRIPTS` compilado contiene `events:` y
  `datesRender` y no contiene `datesSet`
- [x] 2.2 Testing automatizado (Playwright): `170421186-agendaEventoTickets` **no estÃƒÂ¡** en
  `playwright/formularios.json` (manifiesto generado el 2026-09-20, formulario de la plantilla del
  portal de tickets), asÃƒÂ­ que no hay smoke que correr con `npm test -- -g "agendaEventoTickets"`;
  sumarlo al manifiesto queda fuera de este change Ã¢â‚¬â€ dejar constancia en el cierre
- [x] 2.3 Testing con Claude in Chrome contra DESARROLLO, como usuario interno: confirmar
  `FullCalendar.version` 4.x; con una agenda con eventos en varias semanas, ejercitar `linkSiguiente`,
  `linkAnterior`, `ButtonMonth`, `ButtonWeek`, `ButtonDay` y verificar en `read_network_requests` que
  cada cambio dispara `PROC_GET_EVTOS_X_USUARIO` con el `FECHA_DESDE`/`FECHA_HASTA` del rango visible
  y que los eventos pintados corresponden a ese rango; tres clics rÃƒÂ¡pidos en `linkSiguiente` dejan solo
  los eventos del ÃƒÂºltimo perÃƒÂ­odo, sin duplicados; cambiar de agenda en `GRIDAGENDAS` estando en otra
  semana carga esa semana; consola sin errores
- [x] 2.4 Testing con Claude in Chrome (si hay usuario cliente disponible en DESARROLLO; si no, pasar a
  verificaciÃƒÂ³n manual): navegar y cambiar de vista con perfil cliente y verificar que dispara
  `PROC_GET_EVTOS_X_USU_CLIENTE` con el rango visible
- [x] 2.5 VerificaciÃƒÂ³n manual (confirmaciÃƒÂ³n del desarrollador con captura): formato del tÃƒÂ­tulo
  `#dia_actual` en las tres vistas Ã¢â‚¬â€ mes y aÃƒÂ±o en Mensual/Semanal, dÃƒÂ­a largo en Diario Ã¢â‚¬â€ es el
  deseado; grabar un evento estando en otro mes lo muestra sin volver al perÃƒÂ­odo inicial
