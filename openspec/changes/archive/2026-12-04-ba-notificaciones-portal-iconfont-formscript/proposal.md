**Tarea JKmate:** #7047 -- Notificaciones Portal: reemplazar iconos Font Awesome por icon-font propio + mover funciones de onLoad a formScript

## Why

El evento `FORM_onLoad` de Notificaciones Portal (`170771189-notificaciones`) usa iconos Font Awesome
(`<i class="fas fa-...">`) en vez del icon-font propio del sistema ya adoptado en otras partes del
portal (ej. `.icon-bell` en la campanita), y concentra más de 270 líneas con todas las funciones
auxiliares declaradas dentro del propio `onLoad` en lugar del `formScript` del formulario. Ninguna de
las dos cosas es intencional: es deuda de implementación que conviene resolver antes de que el
formulario siga creciendo.

## What Changes

- Reemplazar los 3 iconos Font Awesome del formulario (`fa-check`, `fa-chevron-right` con
  `icono-flecha-notif`, `fa-bell`) por el icon-font propio (`<div class="icon-...">`), reusando
  clases ya existentes (ej. `.icon-bell`) y coordinando con el desarrollador el nombre de clase para
  las que falten.
- Mover todas las funciones auxiliares hoy declaradas dentro de `eventos/170771189-FORM_onLoad.js`
  (`notifFormatearFechaHora`, `notifEscapar`, `notifClaseColorTipo`, `notifUrlTicket`,
  `notifLinkTicket`, `notifIniciales`, `notifAvatarRemitente`, `notifBotonMarcarVisto`,
  `notifTextoGrupo`, `notifTextoItemDropdown`, `notifAgruparPorTicketYTipo`, `notifArmarFilaGrilla`,
  `notifCargarGrilla`, etc.) al `formScript` del formulario.
- Dejar `onLoad` limitado a: registrar los handlers de click delegados y llamar a
  `notifCargarGrilla()`.
- Sin cambios de comportamiento funcional: mismo agrupamiento, mismo armado de HTML, mismos
  webservices invocados -- es refactor de organización de código + cambio de iconografía.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
(ninguna -- este change no modifica ningún requirement de spec existente: el comportamiento
observable documentado en `notificaciones/grilla-notificaciones-agrupadas` y demás specs de
`notificaciones/` no cambia. Es puramente refactor de implementación + cambio visual de iconografía
no especificado a nivel de requirement. Por eso `.openspec.yaml` declara `skip_specs: true`.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771189-notificaciones/eventos/170771189-FORM_onLoad.js`
  (a refactorizar), y el `formScript` del mismo formulario (a crear/ampliar con las funciones
  movidas). Grilla involucrada: `GRID_NOTIFICACIONES`.
- **Tools MCP para el cambio estructural**: ninguna estructural (no se crean/modifican controles ni
  columnas de grilla) -- el `formScript` se edita como código de evento ya existente si ya existe, o
  se crea con `crear_evento_formulario` si el formulario todavía no tiene uno. Editar directamente el
  `.js` de `eventos/170771189-FORM_onLoad.js` (evento ya existente). Protocolo obligatorio: correr
  `compilar_y_previsualizar` después del cambio y verificar `form.html`/`form.json` con lectura
  fresca.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo al
  formulario.
