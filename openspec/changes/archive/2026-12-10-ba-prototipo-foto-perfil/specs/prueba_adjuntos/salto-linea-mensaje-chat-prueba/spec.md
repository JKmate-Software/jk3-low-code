## REMOVED Requirements

### Requirement: Saltos de línea visibles en el chat de prueba
La función `chatPruebaPintarMensajes` SHALL mostrar el mensaje de cada fila (`m.MENSAJE`) con los
mismos saltos de línea con los que fue escrito, sin colapsarlos en una sola línea, conservando el
escape de HTML ya existente.

#### Scenario: Mensaje de prueba con saltos de línea simples
- **WHEN** un mensaje del chat de prueba tiene en `m.MENSAJE` dos o más líneas de texto separadas por
  `\n`
- **THEN** el globo del chat de prueba muestra esas líneas separadas visualmente, no unidas en una
  sola línea

**Reason**: el chat de prueba `CHAT_PRUEBA` se elimina al vaciar `abm/pruebaAdjuntos` para
reutilizarlo como sandbox del prototipo de foto de perfil (tarea JKmate #7155).
**Migration**: no aplica — era un prototipo descartable sin uso productivo ni datos persistidos.
