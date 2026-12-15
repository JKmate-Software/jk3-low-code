## 1. Verificación previa

- [x] 1.1 Confirmar el campo que indica "ticket sin ninguna agenda cargada" (ver `design.md` -
      Decisions): inspeccionar la respuesta real de `PROC_GET_TICKETS_ADMIN_PORTAL` (vía
      `consultar_webservice_por_codigo`/`consultar_parametros_webservice` o una llamada de prueba) y
      verificar que `AGENDA_FECHA` nula/vacía coincide con "cero filas en `EVENTOS` para ese
      `COD_RECLAMO`". Si no coincide, identificar el campo correcto antes de avanzar a la sección 3.

## 2. Implementación — "Sin movimiento"

- [x] 2.1 Editar el click handler de `#stat-sin-movimiento` en
      `eventos/170421179-FORM_SCRIPTS.js` para que, además de activar
      `ESTADOS_BADGE_DEFAULT`/`fechaHasta` (corte 7 días), active también
      `presupuestoPendienteActivo=true` (con jQuery para marcar el badge, nunca
      `document.getElementById`/`querySelector`) y verificar manualmente que un ticket con
      `TIENE_PRESUPUESTO_PENDIENTE=1` fuera de `ESTADOS_BADGE_DEFAULT` aparece en `GRID_MISTICKETS`
      y que `#badge-presupuesto-pendiente` queda marcado activo. Verificado vía Playwright
      (misTicketsInterno.spec.js:1294).
- [x] 2.2 Verificar que el toggle (clickear `#stat-sin-movimiento` estando ya activa) sigue
      desactivando ambos criterios y vuelve la grilla al filtro por defecto. Verificado vía
      Playwright (misTicketsInterno.spec.js:1308).

## 3. Implementación — "Por agendar"

- [x] 3.1 Editar `pasaPorAgendar` (dentro de `cargarTickets()`) en
      `eventos/170421179-FORM_SCRIPTS.js` para aceptar `ESTADO === "PRESUPUESTO APROBADO"` **o**
      `TIENE_PRESUPUESTO_APROBADO===1`, y verificar manualmente que un ticket con
      `ESTADO="PRESUPUESTO APROBADO"` sin el flag en 1 aparece al clickear `#stat-por-agendar`.
      Verificado vía Playwright (misTicketsInterno.spec.js:1324).
- [x] 3.2 Editar `pasaPorAgendar` para excluir cualquier ticket con agenda cargada (vencida o
      vigente) usando el campo confirmado en 1.1, en vez de solo `TIENE_AGENDA_ACTIVA===1`, y
      verificar manualmente que un ticket con agenda vencida queda excluido y uno sin ninguna
      agenda queda incluido. Verificado vía Playwright (misTicketsInterno.spec.js:1324, casos
      9712/9713 vencida/vigente excluidos, 9714 sin agenda incluido).
- [x] 3.3 Ajustar el cálculo del contador de `#stat-por-agendar` para que coincida con la cantidad
      de filas que devuelve `GRID_MISTICKETS` al tener esa card activa, y verificar manualmente que
      ambos números coinciden. Verificado vía Playwright (misTicketsInterno.spec.js:1324, assert
      final contador=2 = filas visibles).

## 4. Implementación — "Nuevos"

- [x] 4.1 Editar el click handler de `#stat-nuevos` en `eventos/170421179-FORM_SCRIPTS.js` para
      marcar también `#badge-presupuesto-pendiente` como activo (jQuery), sin modificar la
      activación de los 8 `ESTADOS_TODOS` ni el rango de fecha de creación de 7 días, y verificar
      manualmente que el badge queda marcado al clickear la card. Verificado vía Playwright
      (misTicketsInterno.spec.js:1362).

## 5. Compilación

- [x] 5.1 Llamar a `compilar_y_previsualizar` tras completar las secciones 2-4 y confirmar
      `exitoso: true` antes de dar la tarea por terminada (aplica igual aunque sea edición directa
      de un evento ya existente).

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear o actualizar `playwright/specs/misTicketsInterno.spec.js` cubriendo: (a) click en
      "Sin movimiento" incluye un ticket con `TIENE_PRESUPUESTO_PENDIENTE=1` fuera de los estados
      default y marca el badge correspondiente; (b) click en "Por agendar" incluye un ticket con
      `ESTADO="PRESUPUESTO APROBADO"` sin el flag, excluye uno con agenda vencida y uno con agenda
      vigente, e incluye uno sin ninguna agenda, con el contador de la card coincidiendo con las
      filas de la grilla; (c) click en "Nuevos" marca el badge de presupuesto pendiente sin alterar
      el resto del resultado; (d) el toggle on/off de las 3 cards vuelve al estado default.
      6 tests agregados (líneas 1294-1393), corridos con `npm test -- specs/misTicketsInterno.spec.js`:
      los 6 pasaron. 2 tests preexistentes de este mismo spec fallaron (switch Todos/Ninguno y
      timing del overlay "caballo"), ninguno relacionado con el código tocado por este change — ver
      nota en el resumen final.

## 7. Verificación manual

- [x] 7.1 Validar en la instancia real, con captura o descripción explícita confirmada por el
      desarrollador, que ningún otro badge/stat-card/switch (Todos/Ninguno, Cancelado/Finalizado,
      resto de cards) cambió su comportamiento respecto al estado previo a este change.
      Confirmado por el desarrollador.
