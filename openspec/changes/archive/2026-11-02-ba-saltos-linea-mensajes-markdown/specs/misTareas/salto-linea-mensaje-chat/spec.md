## Purpose

Asegura que el chat de comentarios del modal de detalle de tarea de `abm/misTareas` muestre los
saltos de línea que el usuario escribió en su mensaje, en vez de mostrarlos colapsados en una sola
línea.

## ADDED Requirements

### Requirement: Saltos de línea visibles en el chat de comentarios de la tarea
El chat de comentarios del modal de detalle de tarea (`#contenedor-mensajes`) SHALL mostrar el
mensaje de cada comentario (`item.MENSAJE`) con los mismos saltos de línea con los que fue escrito,
sin colapsarlos en una sola línea.

#### Scenario: Comentario con saltos de línea simples
- **WHEN** un comentario de la tarea tiene en `item.MENSAJE` dos o más líneas de texto separadas por
  `\n`
- **THEN** el globo del chat de comentarios muestra esas líneas separadas visualmente, no unidas en
  una sola línea

#### Scenario: Comentario de una sola línea
- **WHEN** un comentario de la tarea no tiene ningún salto de línea en su texto
- **THEN** el globo del chat lo muestra igual que antes de este cambio, en una sola línea
