## 1. Apertura de ticket en ventana nueva

- [x] 1.1 En `eventos/170421186-FORM_SCRIPTS.js`, reemplazar `window.location.href = '/abm/detalleTicketInterno?nroTicket=' + codReclamo` por `window.open('/abm/detalleTicketInterno?nroTicket=' + codReclamo, '_blank')` en el handler de `#btnVerTicket` (líneas ~409-414); comentar la línea removida con fecha y desarrollador (no borrar código sin comentario, convención del repo). Verificar releyendo el archivo tras guardar.
- [x] 1.2 Correr `compilar_y_previsualizar` y confirmar en una lectura fresca de `form.html` que el control `#btnVerTicket` no cambió de tipo ni propiedades (el cambio es solo de JS, no de estructura).

## 2. Coordinar alturas de #panelCalendarioAgenda y #panelAgendas (scroll vertical de página)

- [x] 2.1 Con DevTools del navegador (sin automatización), confirmar o descartar si el margen negativo de `#calendarWrapper` (`form.html` línea 47, `margin: -1px`) contribuye al scroll vertical, antes de tocar código. **Confirmado por el desarrollador:** no contribuye, el fix de `#panelAgendas` (2.2) resuelve el scroll por sí solo.
- [x] 2.2 En `aplicarAlturasDisponibles()` (`eventos/170421186-FORM_SCRIPTS.js`, ~línea 61), aplicar con jQuery (`$('#panelAgendas').css(...)`) el mismo valor que ya calcula `calcularAltoMaximoDisponible()` como `max-height` (con `overflow-y: auto`) de `#panelAgendas`, sin invocar `calendar.setOption(...)` en ningún punto de este cambio.
- [x] 2.3 Correr `compilar_y_previsualizar` y confirmar en una lectura fresca de `form.html`/`form.json` que no se modificó ninguna propiedad de control (cambio puro de JS).

## 3. Vista embebida (modoabm)

- [x] 3.1 Con DevTools del navegador (sin automatización), confirmar los selectores reales de topbar y sidebar del sitio (pertenecen al layout general, no a este formulario) y dejar constancia en un comentario en el código. **Confirmado por el desarrollador:** topbar `nav.top-bar` (`navbar top-bar p-0`), sidebar `#sidebar`, breadcrumb `nav.d-flex.align-items-center.mt-3`.
- [x] 3.2 En `eventos/170421186-FORM_ONLOAD.js`, leer `RequestJKMT.Query.get("modoabm")` y, si el valor es distinto de `"0"`, ocultar con jQuery (`.hide()`) topbar, sidebar, el breadcrumb (seteado vía `setBreadcrumb(...)`) y el control Título JK3 "Mi agenda", dejando visibles únicamente `#panelCalendarioAgenda` y `#panelAgendas`.
- [x] 3.3 Verificar que, sin `modoabm` en la URL o con `modoabm=0`, no se ejecuta ningún ocultamiento y el formulario se ve igual que antes de este cambio. Verificado por lectura de código: la guarda `if (modoabm && modoabm !== "0")` es falsy tanto si `RequestJKMT.Query.get` devuelve `null` (parámetro ausente) como si devuelve `"0"`.
- [x] 3.4 Correr `compilar_y_previsualizar` y confirmar en una lectura fresca que no hubo cambios de estructura, solo de JS.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/agendaEventoTickets.spec.js`: caso que abre el modal de un evento con `codReclamo` asociado, hace click en `#btnVerTicket` y valida (`page.waitForEvent('popup')`) que se abre una pestaña nueva hacia `/abm/detalleTicketInterno?nroTicket=...`, y que la pestaña original conserva el modal abierto y los filtros aplicados.
- [x] 4.2 Agregar un caso que cargue el formulario con suficientes agendas en `#panelAgendas` para exceder el alto disponible y valide que `document.documentElement.scrollHeight` no supera `window.innerHeight` (sin scroll de página); y otro caso equivalente con pocas agendas cargadas.
- [x] 4.3 Agregar un caso que cargue el formulario con `?modoabm=1` y valide que topbar/sidebar/breadcrumb/título "Mi agenda" no son visibles y que `#panelCalendarioAgenda`/`#panelAgendas` sí lo son; y otro caso sin el parámetro (o con `modoabm=0`) validando que todo se ve igual que antes del cambio.

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador (captura o descripción explícita de lo visto) que el ajuste de alto de los paneles no reintroduce el bug conocido de FullCalendar 4.4.0 (ningún `calendar.setOption()` tras la creación del calendario) en vista mensual, semanal y diaria. **Confirmado por el desarrollador** (2026-10-20), incluyendo los refinamientos adicionales sobre el cálculo de alto (margen de seguridad de la grilla horaria, alineación de `#panelAgendas` con el alto real del calendario, padding de alineación de `.fc-day-grid`, y mover el scroll de `#panelAgendas` a `.dataTables_scrollBody`).
