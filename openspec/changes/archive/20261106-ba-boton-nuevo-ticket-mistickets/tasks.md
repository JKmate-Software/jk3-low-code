## 1. Preparación

- [x] 1.1 Tomar (checkout) `abm/misTickets` (`COD_PROCESO_SISTEMA` 170421172) en la instancia
      DESARROLLO y verificar que `JK3-ADA/Forms/170421172-misTickets/` queda montado con
      `AGENTS.md`, `form.json`, `form.html` y `eventos/`.
- [x] 1.2 En `form.json`/`form.html` (o con `obtener_estado_formulario` si no está montado el VFS),
      ubicar el control del botón "Abrir nuevo ticket" y confirmar su `ID` real y el archivo del
      evento de click en `eventos/` (convención `<cod_proceso>-<cod_control>-CONTROL_..._CLICK.js`).

## 2. Implementación

- [x] 2.1 Editar directamente el `.js` del evento de click ya existente del botón "Abrir nuevo
      ticket" (es un evento existente, no uno nuevo -- no usar `crear_evento_control`) para que
      navegue a `/abm/emisionreclamo?codCatMensaje=1003`, de la misma forma en que ya navega el link
      "Nuevo ticket" del sidebar de la plantilla Portal de Tickets (`window.location.href =
      "/abm/emisionreclamo?codCatMensaje=1003"` o el mecanismo de navegación que ya use el propio
      evento para otros destinos del formulario).
- [x] 2.2 Llamar `compilar_y_previsualizar` sobre `abm/misTickets`, esperar `exitoso: true`, y
      releer en frío (no reusar una copia previa) el `.js` del evento y `form.html` para confirmar
      que el cambio quedó compilado.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar/actualizar `playwright/specs/misTickets.spec.js`: caso que loguea, navega a
      `abm/misTickets`, hace click en "Abrir nuevo ticket" y verifica que la URL resultante es
      `/abm/emisionreclamo?codCatMensaje=1003`.
- [x] 3.2 Confirmar que el spec existente de la plantilla Portal de Tickets (si lo hay) que verifica
      el link "Nuevo ticket" del sidebar sigue pasando sin cambios -- este change no debe alterar su
      resultado. (No existe tal spec en `playwright/specs/` -- búsqueda por "Nuevo ticket" y
      "emisionreclamo" no encontró ningún caso que cubra el link del sidebar de la plantilla Portal
      de Tickets; queda satisfecha vacuamente.)

## 4. Verificación manual

- [x] 4.1 Click manual en "Abrir nuevo ticket" desde `abm/misTickets` logueado como cliente y
      confirmar visualmente que abre la misma pantalla que "Nuevo ticket" del sidebar (captura o
      descripción explícita de lo visto, con confirmación del desarrollador). Confirmado
      explícitamente por el desarrollador: "ya lo probé a mano".
