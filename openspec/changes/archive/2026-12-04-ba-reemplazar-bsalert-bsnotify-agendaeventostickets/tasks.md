## 1. Implementación

- [x] 1.1 En `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`,
  dentro del handler `$('#btnGuardarEvento').on('click', ...)` (callback de éxito de
  `guardarAsistentesEvento`, línea ~683), reemplazar
  `BSAlert(_cod_evento_editar ? 'Evento actualizado exitosamente' : 'Evento guardado exitosamente')`
  por una rama condicional que use `BSNotify('Evento actualizado exitosamente')` cuando
  `_cod_evento_editar` tiene valor, y `BSNotify('Evento guardado exitosamente')` cuando es un alta
  nueva (ambas ramas pasan de `BSAlert` a `BSNotify`, manteniendo el mismo texto). Verificar
  editando directo el `.js` (evento ya existente, no requiere tool MCP de creación de evento).
- [x] 1.2 Llamar a `compilar_y_previsualizar` sobre el formulario `agendaEventoTickets` y esperar
  `exitoso: true` antes de dar el cambio por aplicado (regla del repo: editar un evento `.js`
  existente igual requiere compilar).

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/agendaEventoTickets.spec.js` (crear si no existe, o agregar caso si
  ya existe), agregar/actualizar un caso que: abra el modal de edición de un evento existente,
  guarde los cambios, y verifique que aparece una notificación `BSNotify` (toast, no bloqueante)
  con el texto "Evento actualizado exitosamente" — y que NO aparece un modal `BSAlert` bloqueante
  para ese caso.
- [x] 2.2 Agregar/actualizar un caso que cubra el alta de un evento nuevo: guardarlo y verificar que
  aparece una notificación `BSNotify` con el texto "Evento guardado exitosamente", y que NO aparece
  un modal `BSAlert` bloqueante para ese caso.

## 3. Verificación manual

- [x] 3.1 Confirmación del desarrollador (captura o descripción explícita) de que, tanto al crear
  un evento nuevo como al actualizar uno existente en `agendaEventoTickets`, se ve la notificación
  tipo toast en vez del modal, con el mismo texto que antes en cada caso.
