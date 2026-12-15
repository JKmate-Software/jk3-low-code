## 1. detalleTicket (170421168)

- [x] 1.1 En `eventos/170421168-FORM_SCRIPTS.js`, comentar (no borrar) con fecha + desarrollador
      `actualizarBadgeFechaSegunScroll()`, `formatearFechaBadge(fechaRaw)` y el listener
      `$("#contenedor-mensajes").off("scroll.badgeFecha").on("scroll.badgeFecha", ...)` y verificar
      que no quede ninguna otra invocación activa a esas dos funciones en el archivo.
- [x] 1.2 En la función que arma el hito del chat (la que define
      `const fecha = formatearFecha(hito.FECHA_HORA);` y pinta
      `data-fecha-hito="${hito.FECHA_HORA}"`), reemplazar esa línea por
      `const fecha = formatearFechaConAnioSiCorresponde(hito.FECHA_HORA);` y verificar que
      `formatearFecha` quede sin otros usos en el archivo (si queda sin uso, comentarla igual con
      fecha + desarrollador en vez de borrarla).
- [x] 1.3 Eliminar el control `#badge-fecha-chat` con la tool MCP `eliminar_control` (no se puede
      borrar a mano del HTML, se regenera en compilación).
      **Nota de implementación**: `#badge-fecha-chat` no era un control propio sino un `<div>`
      embebido en el `TEXTO` del HTMLBOX `CONTROL_FORM_1704234` (contiene también
      `#contenedor-mensajes` y `#btn-scroll-chat`) — `eliminar_control` habría borrado todo el
      HTMLBOX. Se usó `modificar_control(1704234, {TEXTO: ...})` quitando esa línea del HTML en
      vez de `eliminar_control`.
- [x] 1.4 Correr `compilar_y_previsualizar` para `170421168-detalleTicket` y esperar
      `exitoso: true`; luego releer en frío `form.json`/`form.html` buscando el ID puntual de
      `#badge-fecha-chat` (debe haber desaparecido) y confirmando que el hito renderiza con la
      fecha inline actualizada.

## 2. detalleTicketInterno (170421176)

- [x] 2.1 En `eventos/170421176-FORM_SCRIPTS.js`, comentar (no borrar) con fecha + desarrollador
      `actualizarBadgeFechaSegunScroll()`, `formatearFechaBadge(fechaRaw)` y el listener de scroll
      equivalente, y verificar que no quede ninguna otra invocación activa a esas dos funciones en
      el archivo.
- [x] 2.2 Reemplazar, en las tres apariciones de
      `const fecha = formatearFecha(hito.FECHA_HORA);` que arman hitos del chat, la línea por
      `const fecha = formatearFechaConAnioSiCorresponde(hito.FECHA_HORA);` y verificar que
      `formatearFecha` quede sin otros usos en el archivo (si queda sin uso, comentarla igual con
      fecha + desarrollador en vez de borrarla).
- [x] 2.3 Eliminar el control `#badge-fecha-chat` con la tool MCP `eliminar_control`.
      **Nota de implementación**: igual que en 1.3, `#badge-fecha-chat` era un `<div>` embebido en
      el `TEXTO` del HTMLBOX `CONTROL_FORM_1704234` (`COD_PROCESO_SISTEMA_CONTROL` 17042152 en este
      formulario) junto con `#contenedor-mensajes` y `#btn-scroll-chat`. Se usó
      `modificar_control(17042152, {TEXTO: ...})` quitando esa línea en vez de `eliminar_control`.
- [x] 2.4 Correr `compilar_y_previsualizar` para `170421176-detalleTicketInterno` y esperar
      `exitoso: true`; luego releer en frío `form.json`/`form.html` buscando el ID puntual de
      `#badge-fecha-chat` (debe haber desaparecido) y confirmando que el hito renderiza con la
      fecha inline actualizada.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/detalleTicket.spec.js`, reemplazar el caso que verificaba
      `#badge-fecha-chat` al hacer scroll por uno que verifique la fecha inline de un hito del año
      en curso (sin año) y de un hito simulado/fixture de un año distinto (con año antes de la
      hora), y confirmar que `#badge-fecha-chat` ya no existe en el DOM.
- [x] 3.2 Aplicar el mismo reemplazo de caso en `playwright/specs/detalleTicketInterno.spec.js`.
