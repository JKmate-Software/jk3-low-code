## 1. Implementación

- [x] 1.1 En `eventos/170421186-FORM_SCRIPTS.js`, función `iniciarAgendaEventoTickets()`, cambiar
  `slotDuration: "00:10:00"` por `slotDuration: "00:30:00"` en la config de FullCalendar, y
  verificar que `minTime`/`maxTime` queden sin cambios (`"07:00:00"`/`"20:00:00"`)
- [x] 1.2 Revisar si la grilla con el nuevo `slotDuration` sigue etiquetando correctamente cada
  fila (07:00, 07:30, 08:00, ...); si FullCalendar duplica o espacia mal las etiquetas, ajustar
  `slotLabelInterval` a `"00:30:00"` en la misma config, y verificar visualmente que cada fila
  muestre su hora (confirmado por el desarrollador: etiquetas correctas, sin duplicados)
- [x] 1.3 Compilar con `compilar_y_previsualizar` y, recién con esa respuesta `exitoso: true`,
  releer en frío `170421186-FORM_SCRIPTS.js` buscando puntualmente la línea de `slotDuration` para
  confirmar que el cambio quedó persistido

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/agendaEventoTickets.spec.js` (crear si no existe), agregar un caso
  que abra `abm/agendaEventoTickets` en vista semanal y verifique que las filas de la grilla
  horaria (`<tr data-time="...">` que genera FullCalendar) están espaciadas cada 30 minutos entre
  07:00 y 20:00 (por ejemplo, contando filas o leyendo los `data-time` consecutivos)
- [x] 2.2 Agregar un caso análogo para la vista diaria (`timeGridDay`) con la misma verificación de
  intervalo de 30 minutos
- [x] 2.3 Agregar o reutilizar un caso que seleccione un rango sobre la grilla y confirme que la
  creación de un evento sigue funcionando igual que antes del cambio

## 3. Verificación manual

- [x] 3.1 Confirmar visualmente (captura) que la agenda en vista semanal y diaria muestra una fila
  cada 30 minutos entre 07:00 y 20:00, sin solapamientos ni etiquetas duplicadas (confirmado por
  el desarrollador)
