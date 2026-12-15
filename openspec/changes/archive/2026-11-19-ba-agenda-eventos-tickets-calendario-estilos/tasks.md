## 1. Tamaño de fuente del contenido del evento

- [x] 1.1 En el formulario `abm/agendaEventoTickets` (`170421186-agendaEventoTickets`), modificar el
      control `boxEstilosCalendarioAgenda` (`COD_TIPO_CONTROL` 29, bloque `<style>` en su propiedad
      `TEXTO`) con `modificar_control` para agregar `font-size: 0.75rem;` a las reglas
      `.fc-event-id`, `.fc-event-fecha`, `.fc-event-responsable` y `.fc-event-descripcion`, sin tocar
      ninguna otra regla del bloque (orden, colores, `max-height`, media queries existentes).
      Verificar completado: tras compilar (tarea 1.2), las cuatro reglas en `form.html` incluyen
      `font-size: 0.75rem`.

## 2. Proporción de columnas entre panel de calendario y panel de agenda

- [x] 2.1 Modificar la propiedad `RESPONSIVE` del control `panelCalendarioAgenda` de `col-md-8` a
      `col-md-9` con `modificar_control`. Verificar completado: tras compilar (tarea 2.2), `form.json`
      muestra `panelCalendarioAgenda` con `RESPONSIVE: col-md-9`.
- [x] 2.2 Modificar la propiedad `RESPONSIVE` del control `panelAgendas` de `col-md-4` a `col-md-3`
      con `modificar_control`. Verificar completado: tras compilar (tarea 2.2), `form.json` muestra
      `panelAgendas` con `RESPONSIVE: col-md-3`.

## 3. Compilación y verificación en frío

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `abm/agendaEventoTickets` después de aplicar las
      tareas 1.1, 2.1 y 2.2 juntas, y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.html` (buscando puntualmente `boxEstilosCalendarioAgenda`,
      `panelCalendarioAgenda` y `panelAgendas`, no listar el árbol completo) y confirmar que:
      las cuatro clases `.fc-event-*` tienen `font-size: 0.75rem`, `#panelCalendarioAgenda` está en
      `col-md-9` y `#panelAgendas` en `col-md-3`, y ninguna otra regla de estilo cambió.

## 4. Testing

- [x] 4.1 Verificación manual: abrir `abm/agendaEventoTickets` (vista normal y, si aplica,
      embebida desde `detalleTicketInterno`) y confirmar visualmente que el texto de cada evento
      (id/fecha/responsable/descripción) se ve más chico y que el panel de calendario ocupa más
      ancho que el panel de agendas, sin romper el wrap/line-clamp existente. Requiere confirmación
      del desarrollador (captura o descripción explícita de lo visto) -- es un ajuste puramente
      visual que Playwright no puede validar por sí solo (no hay aserción de tamaño de fuente en
      píxeles/rem ni de ancho de columna ya cubierta por un spec existente).
