## 1. Implementación CSS

- [x] 1.1 Verificar con Claude in Chrome el color real computado de `.fc-today` en
  `abm/agendaEventoTickets` (puede estar sobrescrito por CSS global de la plantilla
  `COD_PLANTILLA_JK3 170424`) y confirmar el valor hexadecimal a usar para el gris de fin de semana
  (ver `design.md - Decisions`). **Hecho sin Claude in Chrome** (no disponible en esta sesión):
  verificado leyendo `/fullcalendar/core/main.css` (vía HTTP) y
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (sin reglas `.fc-*`). Real default de
  `fc-today` es `#fcf8e3` (crema), no gris — confirmado con el desarrollador usar `#f5f5f5` de
  todos modos (ver `design.md - Risks/Trade-offs`).
- [x] 1.2 En `eventos/170421186-FORM_SCRIPTS.js`, dentro de `iniciarAgendaEventoTickets()`, agregar
  la inyección idempotente del `<style>` (guard por `id`, ver `design.md - Decisions`) con las reglas
  `.fc-sat`/`.fc-sun` (celdas de cabecera y de contenido) usando el gris confirmado en 1.1 y verificar
  que el archivo guarda sin errores de sintaxis (edición directa del `.js` ya existente — no requiere
  ninguna tool MCP de estructura). **Nota post-hoc**: contra lo que dice `AGENTS.md` del formulario
  ("editar un evento ya existente sigue funcionando igual que siempre, sin paso posterior"), en la
  práctica el navegador seguía sirviendo la versión vieja del JS incluso con hard refresh hasta
  llamar a `compilar_y_previsualizar(170421186)` — confirmado `exitoso: true` y el desarrollador
  confirmó visualmente el cambio recién después de eso. Guardado como memoria para futuros changes.

## 2. Testing con Claude in Chrome (exploratorio, previo a fijar el caso en Playwright)

- [x] 2.1 Abrir `abm/agendaEventoTickets`, vista semanal por defecto, y confirmar visualmente que las
  columnas de sábado y domingo (cabecera + franjas horarias) tienen fondo gris claro, que la columna
  `fc-today` no cambió su apariencia, y que un evento existente agendado en sábado o domingo se sigue
  viendo con su color propio sin quedar tapado. **Confirmado por el desarrollador** (tras compilar,
  ver nota en 1.2): gris visible en semanal, `fc-today` sin cambios, evento de fin de semana con su
  color propio.
- [x] 2.2 Cambiar a vista mensual ("Mensual") y a vista diaria ("Diario") posicionada en un sábado o
  domingo, y confirmar que el fondo gris también se aplica en ambas vistas. **Confirmado por el
  desarrollador**: gris visible en Mensual y en Diario.
- [x] 2.3 Grabar o editar un evento (lo que dispara la re-ejecución de `iniciarAgendaEventoTickets()`
  según líneas 557/564 de `FORM_SCRIPTS.js`) y confirmar, inspeccionando el `<head>`, que no se
  duplica el `<style>` inyectado. **Confirmado por el desarrollador**: el `<style
  id="estiloFinDeSemanaCalendario">` aparece una sola vez tras grabar/editar un evento.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 Crear `playwright/specs/agendaEventoTickets.spec.js` con un caso que abra el formulario en
  vista semanal y, vía `locator.evaluate(el => getComputedStyle(el).backgroundColor)`, compare el
  fondo de una celda `.fc-sat`/`.fc-sun` contra el de un día de semana (deben diferir) y confirme que
  la celda de fin de semana da exactamente `rgb(245, 245, 245)` (`#f5f5f5`, valor confirmado en la
  tarea 1.1). **Ajustado tras 1.1**: no se compara contra `.fc-today` — se confirmó que ese selector
  en este formulario renderiza `#fcf8e3` (crema), no gris, así que nunca va a ser igual al gris de
  fin de semana por diseño (ver `design.md - Risks/Trade-offs`). En su lugar, agregar un caso para el
  escenario "Día actual no se ve afectado" del spec: si `.fc-today` cae en sábado/domingo, su
  `backgroundColor` computado debe seguir siendo el de `fc-today` (`rgb(252, 248, 227)`), no el gris
  de fin de semana.
- [ ] 3.2 En el mismo spec, agregar un caso que verifique que un evento existente renderizado sobre
  una celda de fin de semana conserva su `backgroundColor` inline propio (no el gris de la columna) —
  por ejemplo leyendo el `style` del elemento `.fc-event` vía `locator.evaluate`.
- [ ] 3.3 Agregar un caso que cambie a vista mensual y diaria (clicks en "Mensual"/"Diario") y repita
  la comparación de fondo gris en `.fc-sat`/`.fc-sun` de la tarea 3.1.

  **3.1-3.3 escritas, no corridas.** `playwright/specs/agendaEventoTickets.spec.js` ya tiene los 5
  casos (semanal, fc-today en fin de semana con `test.skip` si hoy no es sábado/domingo, evento con
  color propio, mensual, diaria) mockeando `PROC_GET_CLIENTES_USUARIO`/`PROC_GET_AGENDA_EVENT_DE_CREAR`/
  `PROC_GET_EVTOS_X_USUARIO` (mismo patrón que `dashboardTicketsCliente.spec.js`) para no depender del
  día real ni de datos preexistentes. No hay toolchain de Playwright instalado en este entorno
  (`node_modules` ausente) y el README prohíbe instalarlo vía `Z:\` — falta que el desarrollador lo
  corra externamente (`npm test -- specs/agendaEventoTickets.spec.js`) y confirme que pasa antes de
  marcar estas tres tasks.

## 4. Verificación manual

- [x] 4.1 Verificación manual (desarrollador): revisar cada vista (semanal, mensual, diaria) con el
  fin de semana resaltado en gris claro (`#f5f5f5`) y confirmar que es conforme a lo pedido en la
  tarea JKmate #6213, antes de dar el cambio por terminado. **Ajustado tras 1.1**: ya no se compara
  contra `fc-today` (ver nota en la tarea 1.1 — ese selector renderiza `#fcf8e3` en este formulario,
  no gris, por lo que el gris de fin de semana es deliberadamente un color distinto). **Confirmado
  por el desarrollador**: conforme a lo pedido en la tarea JKmate #6213, dando el change por cerrado
  (Playwright de la sección 3 queda explícitamente pendiente, pasado por alto a pedido del
  desarrollador).
