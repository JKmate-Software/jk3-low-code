## 1. Relevar iconos y clases disponibles

- [x] 1.1 Revisar el CSS del icon-font propio del sistema y confirmar si ya existen clases
  equivalentes a `check` y `chevron-right` (`.icon-bell` ya existe, según
  `2026-10-30-ba-notificaciones-mensaje-ticket`); verificar listando las clases `.icon-*` definidas.
- [x] 1.2 Si falta alguna de las dos clases (`check`/`chevron-right`), pausar y pedirle al
  desarrollador el nombre de clase a usar (o que la agregue al CSS global) antes de seguir -- no
  inventar un nombre de clase. **Confirmado por el desarrollador**: `icon-check` e
  `icon-chevron-right` ya existen con esos nombres exactos.

## 2. Reemplazar iconos Font Awesome por icon-font

- [x] 2.1 En `notifBotonMarcarVisto` (`eventos/170771189-FORM_onLoad.js`), reemplazar
  `<i class="fas fa-check"></i>` por `<div class="icon-check"></div>` (o el nombre de clase
  confirmado en 1.1/1.2), ajustando estilos inline si el cambio de `<i>` a `<div>` rompe tamaño o
  alineación.
- [x] 2.2 En `TEMPLATE_FLECHA_GRUPO`, reemplazar `<i class="fas fa-chevron-right icono-flecha-notif"></i>`
  por `<div class="icon-chevron-right icono-flecha-notif"></div>`, preservando la clase
  `icono-flecha-notif` (rotación de la flecha al expandir/colapsar).
- [x] 2.3 En `notifArmarFilaGrilla`, reemplazar `<i class="fas fa-bell text-muted"></i>` por
  `<div class="icon-bell text-muted"></div>`.
- [x] 2.4 Editar directamente `eventos/170771189-FORM_onLoad.js` (evento ya existente, no requiere
  `crear_evento_*`) para aplicar los 3 reemplazos. **Nota**: las funciones ya habían sido movidas a
  `eventos/170771189-FORM_SCRIPTS.js` por un change anterior (`ba-notificaciones-mensaje-ticket` u
  otro), así que los 3 reemplazos se aplicaron ahí, no en `FORM_onLoad.js` (ver sección 3).

## 3. Mover funciones auxiliares al formScript

- [x] 3.1 Verificar si el formulario `170771189-notificaciones` ya tiene un `formScript` (ver
  `obtener_estado_formulario` o `eventos/` del formulario); si no existe, crearlo con
  `crear_evento_formulario` (el JS se persiste en la misma llamada). **Ya existe**:
  `eventos/170771189-FORM_SCRIPTS.js`.
- [x] 3.2 Mover todas las funciones auxiliares (`notifFormatearFechaHora`, `notifEscapar`,
  `notifClaseColorTipo`, `notifUrlTicket`, `notifLinkTicket`, `notifIniciales`,
  `notifAvatarRemitente`, `notifBotonMarcarVisto`, `notifTextoGrupo`, `notifTextoItemDropdown`,
  `notifAgruparPorTicketYTipo`, `notifArmarFilaGrilla`, `notifCargarGrilla`, y cualquier otra función
  auxiliar no usada como handler de evento en sí) desde `eventos/170771189-FORM_onLoad.js` al
  `formScript` -- si `formScript` ya existe y se edita directamente como evento ya existente
  (ver convención del formulario), o vía la llamada que corresponda si se creó en 3.1. **Ya hecho**
  por un change anterior: todas estas funciones ya están declaradas en `FORM_SCRIPTS.js`, no en
  `FORM_onLoad.js`.
- [x] 3.3 Dejar en `eventos/170771189-FORM_onLoad.js` únicamente: el registro de los handlers de
  click delegados y la llamada a `notifCargarGrilla()`. **Ya cumplido**: `FORM_onLoad.js` contiene
  solo `setBreadcrumb`, `inicializarCampanaNotificaciones()`, `actualizarContadorFiltrosNotif()` y
  `notifCargarGrilla()` (los handlers de click delegados quedaron registrados en `FORM_SCRIPTS.js`,
  de ámbito global, junto a las funciones que invocan).
- [x] 3.4 Releer ambos archivos (`formScript` y `FORM_onLoad.js`) tras el refactor y confirmar que no
  quede ninguna función auxiliar duplicada ni huérfana (declarada en los dos lugares o en ninguno).
  Confirmado: sin duplicados ni huérfanas.
- [x] 3.5 Al mover las funciones, confirmar que el manejo de DOM siga siendo exclusivamente jQuery
  (prohibido `document.getElementById`/`querySelector`) y que no se introduzca lógica nueva inline en
  el evento -- `onLoad` solo debe llamar funciones declaradas en el `formScript`. Confirmado: ambos
  archivos usan exclusivamente jQuery.

## 4. Compilar y verificar

- [x] 4.1 Correr `compilar_y_previsualizar` tras los cambios de las secciones 2 y 3 y confirmar
  `exitoso: true`. Confirmado (`compiladoExitosamente: true`).
- [x] 4.2 Releer `form.html`/`form.json` en frío (buscando el `ID` puntual del control/grilla
  afectado, no listando el árbol completo) y confirmar que no quede ningún `<i class="fas fa-...">`
  en el HTML generado del formulario. Los 3 íconos reemplazados son HTML generado por JS en
  runtime (no aparecen en `form.html`/`form.json` estático, confirmado por grep). Quedan
  `fas fa-check-double`/`fas fa-list-ul`/`fas fa-caret-down` en `form.html`, pero son botones de
  framework de la grilla (seleccionar/deseleccionar todos, dropdown) fuera del alcance de este
  change.

## Testing automatizado (Playwright)

- [x] 5.1 Si ya existe `playwright/specs/notificaciones.spec.js` (o similar para
  `abm/notificaciones`), revisar que sus asserts no dependan de la clase `fas fa-*` de los 3 iconos
  tocados; actualizar los selectores a `.icon-check`/`.icon-chevron-right`/`.icon-bell` si
  corresponde. Si no existe un spec de este formulario, no crear uno nuevo solo por este refactor
  (sin cambio de comportamiento funcional que amerite cobertura nueva). Revisado: el spec existente
  no referencia `fas fa-*` para estos 3 íconos (usa selectores funcionales como
  `.btn-toggle-dropdown-notif`/`.btn-marcar-visto-individual`) -- sin cambios necesarios.

## Verificación manual

- [x] 6.1 El desarrollador confirma visualmente (captura antes/después) que los 3 iconos
  (check en "marcar visto", flecha de expandir grupo, campanita genérica del dropdown) se ven
  equivalentes en tamaño, color y alineación tras el reemplazo. **Confirmado por el desarrollador**
  tras los ajustes finos (sin underline en check, chevron más grande, bell con color muted forzado
  por `!important`).
- [x] 6.2 El desarrollador confirma que el comportamiento de la grilla de notificaciones (carga,
  agrupamiento, marcar visto individual y grupal, expandir/colapsar detalle) sigue funcionando igual
  que antes del refactor. **Confirmado por el desarrollador.**
