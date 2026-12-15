## 1. Implementación

- [x] 1.1 En `eventos/170421176-17042354-CONTROL_FORM_17042354_CLICK.js`, rama `editar` (alrededor de la
      línea ~61, en el callback de éxito de `PROC_EDITAR_MENSAJE_TICKET`, después de
      `recargarMensajes()`), agregar la llamada a `chatTicketEnviarSilencioso(JSON.stringify({ desde:
      window.chatTicketDesde }), window.chatTicketEventoMensaje)` y verificar que el archivo quede
      sintácticamente correcto (sin romper el resto del callback).
- [x] 1.2 En el mismo archivo, rama `eliminar` (alrededor de la línea ~22, en el callback de éxito de
      `PROC_DEL_MEN_TICKET_PORTAL`, después de `recargarMensajes()`), agregar la misma llamada a
      `chatTicketEnviarSilencioso(JSON.stringify({ desde: window.chatTicketDesde }),
      window.chatTicketEventoMensaje)`.
- [x] 1.3 Como este evento ya existe (no es un evento nuevo), compilar con `compilar_y_previsualizar` y
      confirmar `exitoso: true`; luego releer en frío `form.json`/`form.html` buscando el `ID` puntual
      del control `17042354` para confirmar que el cambio quedó reflejado.

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): actualizar o crear el spec en
      `playwright/specs/detalleTicketInterno.spec.js` agregando dos casos -- (a) Admin A edita un
      mensaje propio y Admin B (misma sesión/ticket en otra pestaña/contexto) ve el mensaje editado
      reflejado sin recargar, (b) Admin A elimina un mensaje propio y Admin B lo ve eliminado reflejado
      sin recargar -- reusando el patrón de dos contextos/pestañas que ya deben existir para los
      escenarios de "mensaje nuevo" de esta misma capability, si el spec ya los cubre.
- [x] 2.2 Verificación manual: confirmar con el desarrollador (captura o descripción explícita) que,
      en una instancia real, enviar y responder mensajes sigue funcionando sin doble broadcast ni
      regresión tras el cambio.
