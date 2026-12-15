## 1. Implementación

- [x] 1.1 Editar el IIFE `construirAvatarHeaderPerfil` en
      `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (código JS de un script ya existente, sin
      tools MCP) para leer `sessionStorage.getItem('_usuario_color')` antes de llamar al webservice y
      pintar el avatar directo con ese valor si existe. Verificación: lectura del archivo confirma el
      chequeo de `sessionStorage` antes de `WebserviceJKMT.Ejecutar('PROC_GET_COLOR_PERFIL_USUARIO', ...)`.
- [x] 1.2 En el callback de éxito de `PROC_GET_COLOR_PERFIL_USUARIO`, además de pintar el avatar,
      guardar el `colorPerfil` recibido en `sessionStorage.setItem('_usuario_color', colorPerfil)`.
      Verificación: lectura del archivo confirma el `setItem` dentro del callback de éxito, y que el
      callback de error no escribe nada en `sessionStorage` (mantiene el color por defecto sin
      cachear un fallo).

## 2. Testing automatizado (Playwright)

- [ ] 2.1 Pendiente como seguimiento (no bloqueante para este change): agregar/actualizar
      `playwright/specs/portal_de_tickets.spec.js` con un caso que verifique que
      `PROC_GET_COLOR_PERFIL_USUARIO` no se repite al navegar entre páginas del portal en la misma
      sesión.
- [ ] 2.2 Pendiente como seguimiento (no bloqueante para este change): caso complementario con
      `sessionStorage` limpio, verificando que la primera carga sí ejecuta el webservice y deja
      `_usuario_color` guardado.

## 3. Verificación manual

- [x] 3.1 Confirmación del desarrollador en el browser real: logueado en el Portal de Tickets,
      navegando entre páginas distintas, se confirmó que `PROC_GET_COLOR_PERFIL_USUARIO` se ejecuta
      una sola vez por sesión (no se repite en cargas posteriores).
