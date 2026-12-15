# salto-linea-mensaje-chat Specification

## Purpose

Asegura que el chat de comentarios del modal de detalle de tarea de `abm/misTareas` muestre los
saltos de línea que el usuario escribió en su mensaje, en vez de mostrarlos colapsados en una sola
línea.

## Requirements

### Requirement: Saltos de línea visibles en el chat de comentarios de la tarea
El chat de comentarios del modal de detalle de tarea (`#contenedor-mensajes`) SHALL renderizar el
mensaje de cada comentario (`item.MENSAJE`) como Markdown, usando
`marked.parse(item.MENSAJE || '', { breaks: true })`, de forma que la sintaxis de Markdown (negrita,
listas, encabezados, separadores, etc.) se muestre como el HTML correspondiente en vez de como texto
plano con los símbolos literales. Los saltos de línea simples (`\n`) SHALL seguir mostrándose como
líneas separadas, cubiertos por la opción `breaks: true` de `marked`.

#### Scenario: Comentario con sintaxis Markdown
- **WHEN** un comentario de la tarea tiene en `item.MENSAJE` texto con sintaxis Markdown (por ejemplo
  negrita `**texto**`, una lista con `-` o un encabezado `#`)
- **THEN** el globo del chat de comentarios muestra el HTML correspondiente (negrita, lista o
  encabezado), no los símbolos de Markdown como texto literal

#### Scenario: Comentario con saltos de línea simples
- **WHEN** un comentario de la tarea tiene en `item.MENSAJE` dos o más líneas de texto separadas por
  `\n`, sin ninguna otra sintaxis de Markdown
- **THEN** el globo del chat de comentarios muestra esas líneas separadas visualmente, no unidas en
  una sola línea

#### Scenario: Comentario de una sola línea
- **WHEN** un comentario de la tarea no tiene ningún salto de línea ni sintaxis de Markdown en su
  texto
- **THEN** el globo del chat lo muestra igual que antes de este cambio, en una sola línea
