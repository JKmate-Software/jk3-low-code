## 1. Detección de "única tarea activa" y control del selector

- [x] 1.1 En `170421183-FORM_SCRIPTS.js`, dentro de `onEnd` (caso "sacar de EN_CURSO hacia otra
  columna"), calcular si la tarea arrastrada era la única activa (`tareaActiva.length === 1`) y
  guardar ese resultado en una variable de módulo (ej. `requiereSeleccionDescanso`) junto con el
  resto del estado que ya se setea ahí (`tareaAPausar`, `columnaDestinoPausa`, etc.). Verificar
  agregando un `console.log` temporal (o inspección con Claude in Chrome) que el valor sea `true`
  solo cuando hay una única tarea en `EN_CURSO`.
  > Verificado con Claude in Chrome contra DESARROLLO (autorizado explícitamente por el
  > desarrollador). El código ya existía de una sesión previa sin verificar; el `console.log`
  > temporal se retiró una vez confirmado el valor correcto (`totalActivasAlSacar=1
  > requiereSeleccionDescanso=true` con una sola tarea activa, `=2`/`false` con dos). Causa de que
  > pareciera no funcionar: nunca se había llamado a `compilar_y_previsualizar` tras editar el
  > evento — la tool aclara que también hace falta compilar después de cambios de eventos, no solo
  > de estructura (contradice lo que dice `AGENTS.md` del formulario).
- [x] 1.2 Condicionar el `$("#CONTROL_FORM_17042416").parent().hide()` existente en ese mismo bloque:
  mostrar (`.show()`) el selector "Motivo de pausa" cuando `requiereSeleccionDescanso` es `true`, y
  mantener el `.hide()` actual en caso contrario. Verificar abriendo el tablero con Claude in Chrome:
  con una sola tarea en curso, arrastrarla a "Finaliza desarrollo" y confirmar que el selector
  aparece visible en `modal-detener`.
  > Verificado con Claude in Chrome tras compilar. Selector visible con 1 tarea activa, oculto con
  > 2 (regresión, ver 3.4).

## 2. Validación y envío del parámetro al backend

- [x] 2.1 En `170421183-17042411-CONTROL_FORM_17042411_CLICK.js`, rama `esDetencionPorMovimiento`,
  agregar la validación de `#txtcodasignacionjk3` (mismo patrón que `notaDet`/`porcentajeAvanceDet`:
  `BSNotify` + `return`) cuando `requiereSeleccionDescanso` sea `true`. Verificar con Claude in
  Chrome: intentar confirmar "Detener" sin elegir tarea de descanso y comprobar que aparece el aviso
  y no se dispara ninguna llamada de red a `SET_DESCANSO_HORARIOS_DESA`.
  > Verificado: aparece "Debes seleccionar un motivo de descanso" y no se dispara la llamada
  > (confirmado por `read_network_requests`).
- [x] 2.2 En el mismo archivo, incluir `COD_ASIGNACION_JK3_PAUSA: $("#txtcodasignacionjk3").val()` en
  el payload que ya arma la llamada a `WebserviceJKMT.Ejecutar('SET_DESCANSO_HORARIOS_DESA', ...)`
  (hoy no se envía en esta rama). Verificar con Claude in Chrome (Network / `read_network_requests`)
  que el POST a `SET_DESCANSO_HORARIOS_DESA` incluye `COD_ASIGNACION_JK3_PAUSA` con el valor
  seleccionado en `grillaselectasig`.
  > Verificado de punta a punta: al confirmar "Detener" con "Horario de almuerzo" seleccionado, el
  > procedure dejó esa tarea de descanso activa en el tablero (columna EN CURSO). Gap encontrado y
  > resuelto (confirmado con el desarrollador antes de aplicarlo): `grillaselectasig` nunca se
  > llenaba con datos en este flujo de arrastre (solo se poblaba en el flujo separado del botón
  > timer-play, en `FORM_ONLOAD.js`) — se agregó la misma llamada a `GET_ASIGNACION_DESC` dentro de
  > `onEnd` cuando `requiereSeleccionDescanso` es `true`.
- [x] 2.3 Confirmar (lectura de código, sin cambios) que cuando `requiereSeleccionDescanso` es
  `false` el payload sigue sin `COD_ASIGNACION_JK3_PAUSA` o lo envía vacío, preservando el
  comportamiento actual para el caso de más de una tarea activa.
  > La lectura de código no alcanzó: enviar `COD_ASIGNACION_JK3_PAUSA` como string vacío rompía
  > `SET_DESCANSO_HORARIOS_DESA` en runtime (`SyntaxError`/`FormatException` del lado del servidor,
  > "The input string '' was not in a correct format" — el parámetro es `INTEGER` en el procedure).
  > Se corrigió armando el payload condicionalmente: la clave `COD_ASIGNACION_JK3_PAUSA` solo se
  > agrega al objeto cuando `requiereSeleccionDescanso` es `true`, en vez de enviarla siempre con
  > `$("#txtcodasignacionjk3").val()`. Verificado con 2 tareas activas: ya no tira error y la tarea
  > se mueve correctamente sin exigir selección.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/misTareas.spec.js`, agregar un caso que deje al desarrollador de
  prueba con una sola tarea en `EN_CURSO`, arrastre esa tarjeta a la columna "Finaliza desarrollo" y
  verifique que el selector "Motivo de pausa" (`#CONTROL_FORM_17042416`) queda visible en
  `modal-detener`.
  > Test agregado y en verde. `asegurarCantidadDeActivas`/`iniciarUnaTareaDesdePorIniciar` dejan el
  > tablero real (instancia `CREAR`) con exactamente 1 tarea activa antes del caso, arrastrando
  > desde cualquier columna no-`EN_CURSO` con datos disponibles (no solo "Por iniciar", que puede
  > quedar vacía entre corridas contra la misma instancia compartida).
- [x] 3.2 Agregar un caso que, en ese mismo escenario, intente click en "Detener" sin seleccionar
  ninguna tarea de descanso y verifique que se muestra el aviso (`BSNotify`) y que no se dispara la
  llamada a `SET_DESCANSO_HORARIOS_DESA` (reutilizar el patrón `espiarLlamadaWebservice` ya presente
  en el archivo).
  > Test agregado y en verde (`capturarLlamadaWebservice`, variante de `espiarLlamadaWebservice` que
  > además expone los parámetros del POST).
- [x] 3.3 Agregar un caso que complete el flujo (seleccionar una tarea de descanso, click en
  "Detener") y verifique, espiando la llamada a `SET_DESCANSO_HORARIOS_DESA`, que el POST incluye
  `COD_ASIGNACION_JK3_PAUSA` con el valor esperado.
  > Test agregado y en verde. La selección en `grillaselectasig` se hace clickeando la celda SEL
  > (primera columna) de la fila, no la fila entera -- es la que dispara `SeleccionFila`.
- [x] 3.4 Agregar un caso de regresión: con dos o más tareas activas, arrastrar una fuera de
  `EN_CURSO` y verificar que el selector "Motivo de pausa" NO aparece y que "Detener" no lo exige
  (comportamiento actual sin cambios).
  > Test agregado y en verde. `asegurarCantidadDeActivas` remide la cantidad real de tarjetas en
  > `EN_CURSO` después de cada acción (no confía en un contador incremental local), por si un
  > límite de tareas simultáneas del entorno reemplaza en vez de sumar.
  >
  > Nota de infraestructura para las 4: `.dragTo()` de Playwright no enganchaba de forma confiable
  > con el drag-and-drop de SortableJS (quedaba como click sin efecto) -- se arma el arrastre a mano
  > con `page.mouse` (un primer paso corto para que SortableJS detecte el inicio del drag, y una
  > pausa antes de soltar) y se reintenta el arrastre completo unas pocas veces si el modal esperado
  > no llega a abrirse. Suite corrida completa (7/7 en verde) con
  > `npm test -- specs/misTareas.spec.js` contra la instancia real `CREAR`.

## 4. Verificación con Claude in Chrome (exploración previa a fijar los specs)

- [x] 4.1 Antes de escribir los casos de la sección 3, reproducir manualmente los cuatro escenarios
  (3.1 a 3.4) contra la instancia de `DESARROLLO` con Claude in Chrome, para confirmar el
  comportamiento exacto (selectores, mensajes, timing del modal) antes de fijarlo en Playwright.
  > Reproducidos los 4 escenarios contra la instancia real (`CREAR`, con tareas de prueba
  > `#D-5956`/`#D-5856`), con autorización explícita del desarrollador para manejar Claude in
  > Chrome directamente en esta ocasión. Comportamiento confirmado: selector visible + log
  > `requiereSeleccionDescanso=true` (1 activa), aviso `BSNotify` sin llamada de red al confirmar
  > sin selección, tarea de descanso queda activa al confirmar con selección, selector ausente con
  > 2 activas.
