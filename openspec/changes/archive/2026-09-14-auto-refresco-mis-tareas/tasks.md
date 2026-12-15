## 1. Botón de refresco manual

- [x] 1.1 Crear el control de tipo botón "Refrescar" en la cabecera del tablero de
      `170421183-misTareas` con `crear_control` (ancho vía `RESPONSIVE`, sin estilos en línea) y
      verificar que el nuevo control aparece con su ID en `form.json` tras compilar.
- [x] 1.2 Crear el evento de click del botón con `crear_evento_control`, invocando únicamente
      `recargarTareas()`, y verificar (leyendo el `.js` generado en `eventos/`) que no duplica la
      llamada a `GET_ASIGNACION_DESARROLLADORES` fuera de esa función.

## 2. Polling automático cada 5 minutos

- [x] 2.1 Agregar en `170421183-FORM_SCRIPTS.js` la variable `pollingRecargaTareasId` (inicializada
      en `null`, distinta de `timerIntervalId` ya existente) y la función que arranca el
      `setInterval` de 300000 ms, verificando antes de cada disparo si
      `$('#modal-agregar-tarea').is(':visible')` para omitir el ciclo en ese caso (ver
      design.md - Decisions); verificar leyendo el archivo que la función quedó declarada en
      `SCRIPT`, no inline en un evento.
- [x] 2.2 Actualizar el evento `170421183-FORM_ONLOAD.js` para arrancar el polling (llamando a la
      función de 2.1) junto al `recargarTareas()` que ya corre hoy en `onLoad`, y verificar
      manualmente en el navegador que el `setInterval` queda activo (inspeccionar
      `window.pollingRecargaTareasId` distinto de `null` tras cargar la vista).
      Verificado contra `http://telemedicina.jakemate.net:19080/abm/misTareas`:
      `window.pollingRecargaTareasId === 36` (≠ `timerIntervalId === 35`) tras cargar la vista.
- [x] 2.3 Crear el evento `onUnload` del formulario `170421183-misTareas` con
      `crear_evento_formulario` (no existe todavía) que haga `clearInterval(pollingRecargaTareasId)`
      y verifique, releyendo `eventos/eventos.json` tras compilar, que el evento quedó declarado.

## 3. Compilación y verificación en frío

- [x] 3.1 Correr `compilar_y_previsualizar` tras la tanda de cambios estructurales (1.1, 1.2, 2.3) y
      esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` (buscando el ID puntual del botón nuevo, no listando
      el árbol completo) y confirmar que el control y sus eventos quedaron persistidos como se
      esperaba.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/misTareas.spec.js` con un caso que haga click en el
      botón "Refrescar" y verifique que se dispara una llamada a `GET_ASIGNACION_DESARROLLADORES` y
      que el tablero (`.kanban-list`) sigue mostrando las tarjetas esperadas después del repintado.
- [x] 4.2 Sumar al mismo spec un caso que, con timers mockeados (`page.clock` de Playwright), avance
      300000 ms y verifique que se dispara una nueva llamada a `GET_ASIGNACION_DESARROLLADORES` sin
      interacción del usuario.
- [x] 4.3 Sumar un caso que abra el modal de alta/edición de tarea (`#modal-agregar-tarea`), avance
      300000 ms con timers mockeados, y verifique que en ese ciclo NO se dispara una llamada nueva a
      `GET_ASIGNACION_DESARROLLADORES` mientras el modal sigue visible.
      Los 3 casos corridos contra `CREAR` (`npm test -- specs/misTareas.spec.js`): **3 passed**.

## 5. Verificación manual

- [ ] 5.1 Confirmar con el desarrollador (captura o descripción explícita) que, tras navegar fuera de
      la vista de tareas y volver a entrar, no queda un `setInterval` viejo corriendo en segundo
      plano (por ejemplo, verificando en devtools que no se disparan llamadas duplicadas a
      `GET_ASIGNACION_DESARROLLADORES` cada 5 minutos tras varias entradas/salidas de la vista).
