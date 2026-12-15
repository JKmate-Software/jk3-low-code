## Context

En `abm/notificaciones`, el panel de filtros (`PANEL_FILTROS_NOTIF`, contenedor
`#PANEL_FILTROS_NOTIF-COLLAPSE`) se muestra como popover vía la clase `.filtros-popover`, definida
como `<style>` inyectado por JS en el evento `170771189-FORM_SCRIPTS.js` (bloque identificado por el
id `#estilo-notif-flecha`, ya existente). Esa clase fija `overflow-y:auto` y `max-height:70vh` para
permitir scroll interno cuando el contenido del panel no entra.

Los inputs `FECHA_DESDE_FILTRO_NOTIF`/`FECHA_HASTA_FILTRO_NOTIF` son controles `INPUT DATE2` con
clase `datepicker`, inicializados globalmente por `api/cControlesAjax.js` (`$('.datepicker').datetimepicker(...)`,
Tempusdominus/eonasdan bootstrap-datetimepicker) — ese archivo es compartido por todos los
formularios que usan `INPUT DATE2`, no es un evento propio de `abm/notificaciones`. El widget del
calendario se posiciona `absolute` relativo a su contenedor y queda recortado por el `overflow-y:auto`
de `.filtros-popover`.

Ver proposal.md - Why.

## Goals / Non-Goals

**Goals:**
- Que el calendario de `FECHA_DESDE_FILTRO_NOTIF`/`FECHA_HASTA_FILTRO_NOTIF` se muestre completo al
  abrirse, sin ser recortado por `.filtros-popover`.
- Que el fix quede acotado a `abm/notificaciones` — sin tocar el comportamiento del datepicker en
  otros formularios que comparten `api/cControlesAjax.js`.
- Preservar el scroll interno existente de `.filtros-popover` para el resto de su contenido.

**Non-Goals:**
- No se modifica la inicialización global del datepicker en `api/cControlesAjax.js` (afectaría a
  todos los formularios que usan `INPUT DATE2`).
- No se cambia la lógica de filtrado server-side ni el contador de filtros activos.

## Decisions

- **Dónde se implementa**: el fix va en el evento ya existente `170771189-FORM_SCRIPTS.js` (edición
  directa del `.js`, sin crear un evento nuevo), agregando lógica específica para los dos inputs de
  fecha del panel de filtros — nunca en `api/cControlesAjax.js`, que es la inicialización compartida
  por otros formularios.
- **Enfoque técnico**: reposicionar/desacoplar el widget del calendario del contenedor con overflow
  acotado (en vez de aflojar el `overflow` de `.filtros-popover` a `visible`, lo que rompería el
  scroll interno existente para el resto de filtros). La forma concreta (mover el widget a `body` al
  abrirse y reposicionarlo bajo el input, u otra opción de configuración del propio plugin de
  datetimepicker si expone una para este caso) se resuelve durante la implementación, probando contra
  el plugin realmente cargado en runtime — no se fija acá para no comprometerse a una API de plugin
  sin confirmar contra el código real.

## Risks / Trade-offs

- [Riesgo] Si el calendario se desacopla visualmente del input (ej. moviéndolo a `body`), hay que
  recalcular su posición en scroll/resize de la ventana mientras está abierto → Mitigación:
  recalcular en los eventos de apertura del propio plugin (`show`) y, si el plugin lo dispara, en
  scroll/resize mientras el picker esté visible; verificar manualmente en ambas resoluciones
  (escritorio y mobile/tablet, mismo criterio que `misTareas/filtros-panel-flotante`).
- [Riesgo] Cualquier selector CSS/JS demasiado genérico (ej. `.datepicker` a secas) podría afectar
  otros date pickers fuera del panel de filtros dentro del mismo formulario → Mitigación: acotar el
  fix explícitamente a `#FECHA_DESDE_FILTRO_NOTIF`/`#FECHA_HASTA_FILTRO_NOTIF` dentro de
  `#PANEL_FILTROS_NOTIF-COLLAPSE`.
