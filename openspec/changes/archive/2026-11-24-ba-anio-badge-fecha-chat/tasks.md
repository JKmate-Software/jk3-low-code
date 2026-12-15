## 1. detalleTicketInterno

- [x] 1.1 En `eventos/170421176-FORM_SCRIPTS.js`, localizar/definir la función
  `formatearFechaBadge(fechaRaw)` invocada por `actualizarBadgeFechaSegunScroll()` y ajustarla para
  que agregue el año al texto cuando la fecha pertenezca a un año distinto al actual, reusando el
  mismo criterio ya implementado en `formatearFechaConAnioSiCorresponde(fecha)` (misma función
  SCRIPT, usada hoy para el panel de agenda) en vez de duplicar la lógica de comparación de año.
  Verificar comparando manualmente el resultado para una fecha del año en curso (sin año) y una de
  un año anterior (con año al final).
- [x] 1.2 Como esta tarea edita el código de eventos ya existentes (no crea un evento nuevo), no
  requiere ninguna tool MCP de estructura (`crear_control`/`modificar_control`/`crear_evento_*`).
  Igual, después de guardar el `.js`, llamar `compilar_y_previsualizar` para el formulario
  `detalleTicketInterno` y esperar `exitoso: true`.

## 2. detalleTicket

- [x] 2.1 Aplicar el mismo ajuste en `eventos/170421168-FORM_SCRIPTS.js` (formulario
  `detalleTicket`): localizar/definir `formatearFechaBadge(fechaRaw)` invocada por
  `actualizarBadgeFechaSegunScroll()` y agregar el año cuando corresponda, reusando el criterio de
  `formatearFechaConAnioSiCorresponde(fecha)` ya presente en ese mismo archivo. Verificar con el
  mismo criterio manual que en 1.1.
- [x] 2.2 Después de guardar el `.js`, llamar `compilar_y_previsualizar` para el formulario
  `detalleTicket` y esperar `exitoso: true`.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): actualizar o crear
  `playwright/specs/detalleTicketInterno.spec.js` y `playwright/specs/detalleTicket.spec.js` con un
  caso que verifique que `#badge-fecha-chat` muestra la fecha sin año para un mensaje del año en
  curso y con año para un mensaje de un año anterior, en ambos formularios.
- [x] 3.2 Verificación manual: confirmar visualmente en una instancia real, para cada formulario,
  que al hacer scroll hasta un mensaje de chat de un año anterior el badge muestra el año, y que al
  volver a un mensaje del año actual el badge deja de mostrarlo. Requiere confirmación explícita
  del desarrollador (preferentemente con captura).
