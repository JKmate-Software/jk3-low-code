## Purpose

Asegura que el prototipo de chat `CHAT_PRUEBA` de `abm/pruebaAdjuntos` muestre los saltos de línea
de cada mensaje, en vez de mostrarlos colapsados en una sola línea, igual que el resto de los chats
del sistema relevados en esta misma tarea.

## ADDED Requirements

### Requirement: Saltos de línea visibles en el chat de prueba
La función `chatPruebaPintarMensajes` SHALL mostrar el mensaje de cada fila (`m.MENSAJE`) con los
mismos saltos de línea con los que fue escrito, sin colapsarlos en una sola línea, conservando el
escape de HTML ya existente.

#### Scenario: Mensaje de prueba con saltos de línea simples
- **WHEN** un mensaje del chat de prueba tiene en `m.MENSAJE` dos o más líneas de texto separadas por
  `\n`
- **THEN** el globo del chat de prueba muestra esas líneas separadas visualmente, no unidas en una
  sola línea
