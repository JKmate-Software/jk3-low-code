## 1. Función compartida de delay del loader

- [x] 1.1 En el `SCRIPT` del formulario `abm/misTareas` (`170421183-misTareas`), agregar una función
      camelCase (ej. `mostrarLoaderConDelay(selectorLoader, delayMs)`) que programe con
      `setTimeout` el `show()` del loader a los 500ms, y una función complementaria (ej.
      `cancelarLoaderConDelay(selectorLoader)`) que haga `clearTimeout` del timer pendiente y oculte
      el loader si ya llegó a mostrarse — sin lógica inline en los eventos que la consuman. Verificar
      leyendo el archivo `.js` del evento de `SCRIPT` que ambas funciones quedaron declaradas y sin
      errores de sintaxis (no requiere compilación, es edición directa de un evento existente).

## 2. Aplicar el delay en cada componente del modal de detalle

- [x] 2.1 En el handler que dispara `GET_ARCHIVO_ASIGNACION` (descripción/adjuntos), reemplazar el
      `show()`/`hide()` inmediato del loader `.loader-carga-primary` por
      `mostrarLoaderConDelay(...)` antes de `WebserviceJKMT.Ejecutar(...)` y `cancelarLoaderConDelay(...)`
      en el callback de éxito y en el de error. Verificar revisando el `.js` editado que no quedó
      ningún `show()`/`hide()` directo del loader en ese handler.
- [x] 2.2 Aplicar el mismo reemplazo en el handler de `PROC_GET_MENSAJES_ASIGNACION` (chat,
      `#contenedor-mensajes`). Verificar de la misma forma que 2.1.
- [x] 2.3 Aplicar el mismo reemplazo en el handler de `GET_HORARIOS_ASIGNACION` (planificación,
      `#contenedor-historial`). Verificar de la misma forma que 2.1.
- [x] 2.4 Aplicar el mismo reemplazo en el handler de `PROC_GET_AGENDAS_TICKET_ADMIN` (agenda,
      `#agenda-lista`). Verificar de la misma forma que 2.1.
- [x] 2.5 Aplicar el mismo reemplazo en el handler de `PROC_GET_TAREAS_ASOCIADAS` ("otras tareas del
      ticket", `#lista-pendientes`). Verificar de la misma forma que 2.1.

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar` para el formulario `abm/misTareas` y confirmar
      `exitoso: true` antes de dar los cambios de eventos por terminados (aplica igual aunque sean
      ediciones de eventos ya existentes, no estructura nueva).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/misTareas.spec.js` con un caso que simule latencia
      baja (< 500ms) en los webservices del modal de detalle (mock/intercept de red) y verifique que
      `.loader-carga-primary` nunca se vuelve visible en ninguno de los componentes del modal.
- [x] 4.2 Agregar un caso en el mismo spec que simule latencia alta (> 500ms, ej. retrasando la
      respuesta interceptada) y verifique que `.loader-carga-primary` se muestra pasado el umbral y
      se oculta al resolver la respuesta.

## 5. Verificación manual

- [x] 5.1 Abrir el detalle de una tarea contra la instancia real (carga típica, sin latencia
      artificial) y confirmar visualmente que no hay parpadeo del loader — pedir confirmación del
      desarrollador (captura o descripción explícita de lo observado), ya que el comportamiento
      visual de un parpadeo de UI real no queda completamente cubierto por el mock de Playwright.
