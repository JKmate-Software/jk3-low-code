## 1. Relevar el evento actual

- [x] 1.1 Ubicar en `AGENTS.md` de `JK3-ADA/Forms/170771189-notificaciones/` el evento que arma
      `_HTML_TICKET` para la columna `CONTROL_GRID_170772737_3` (probablemente `ONPINTARCELDA` de
      esa columna) y confirmar su archivo en `eventos/` -- verificar leyendo el `.js` existente, sin
      asumir el nombre del archivo por convención.

## 2. Implementar el truncado con ellipsis

- [x] 2.1 Editar el `.js` del evento ya existente (según 1.1) para envolver el HTML de
      `_HTML_TICKET` en un elemento con recorte visual (`overflow: hidden`, `text-overflow:
      ellipsis`, `white-space: nowrap`, `max-width: 100%`, vía estilo inline del elemento generado o
      clase ya existente en el proyecto -- no tocar `RESPONSIVE` de la columna) y agregar el `title`
      del elemento con el texto completo del título del ticket para preservar el acceso al texto
      íntegro vía tooltip. Mantener el `return valor;` final del handler. Verificar con una lectura
      del archivo editado que el cambio quedó aplicado.
      **Corrección post-verificación manual (4.1):** el desarrollador reportó que la grilla seguía
      haciendo scroll horizontal en vez de truncar -- `max-width:100%` en el span no restringe nada
      porque la grilla no tiene `table-layout:fixed` ni ancho fijo en la columna, así que el `<td>`
      crecía para acomodar el texto antes de que el `overflow:hidden` del span tuviera efecto.
      Reemplazado por el mismo patrón que `misTicketsInterno` (`CONTROL_FORM_17042206`, clase
      `.vista-reducida-truncado`): clase CSS propia (`.notif-ticket-truncado`) con `max-width: 22vw`
      fijo en vw sobre el span, inyectada una sola vez en el `<style id="estilo-notif-flecha">` que
      ya arma este mismo evento (en vez de estilo inline), reemplazando el `htmlTicket` anterior.
- [x] 2.2 Compilar con `compilar_y_previsualizar` y, tras la respuesta `exitoso: true`, releer en
      frío el `form.html`/`form.json` buscando puntualmente `CONTROL_GRID_170772737_3` para confirmar
      que la compilación tomó el cambio.
      **Recompilado** tras la corrección de 2.1 -- `exitoso: true`, confirmado leyendo en frío el
      `.js` del evento con la clase `.notif-ticket-truncado` aplicada.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/notificaciones.spec.js` (crear si no existe), agregar un caso que
      cargue `abm/notificaciones` con un ticket de título largo conocido en el entorno de prueba y
      verifique que la celda de la columna "Ticket" tiene `text-overflow: ellipsis` (o la clase
      equivalente aplicada) y que el atributo `title` del elemento contiene el título completo del
      ticket.
      **Re-verificado** tras la corrección de 2.1 (clase externa en vez de estilo inline): corrida
      acotada con `-g "ticket con título"` -- `2 passed`, el `toHaveCSS('text-overflow', 'ellipsis')`
      sigue cumpliéndose con el estilo computado de `.notif-ticket-truncado`.
- [x] 3.2 Agregar un caso que verifique que un ticket con título corto (que entra en el ancho de la
      celda) se muestra completo, sin truncar, para no regresionar el caso simple.
      **Re-verificado** junto con 3.1 (misma corrida, mismo filtro `-g`) -- pasa sin cambios.

## 4. Verificación manual

- [x] 4.1 Verificación manual (visual/layout, no automatizable por Playwright de forma confiable):
      el desarrollador confirma -- preferentemente con captura -- que en `abm/notificaciones` un
      ticket de título largo se ve truncado con "..." sin generar scroll horizontal en la grilla, y
      que al pasar el mouse sobre la celda aparece el tooltip con el título completo.
      **Confirmado por el desarrollador** tras probarlo en vivo.
