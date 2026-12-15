## 1. Implementación

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js`, función `construirTarea(tarea)`, cambiar el
      `border-left` del `card-body` (actualmente `3px solid ${prio.color}`) a `3px solid #888888`
      cuando `ESTADO_ASIGNACION === 'EN_CURSO'` y `ES_DESCANSO` es `1`/`true`, verificando con
      lectura del archivo que la condición cubre exactamente ese caso.
- [x] 1.2 En la misma función, ocultar el `<span class="badge ${prio.badge}">${prio.nombre}</span>`
      bajo esa misma condición, verificando que el resto del markup de la card no se vea afectado.
- [x] 1.3 En el contenedor del timer (`contenedorCentro`, clases `border-top border-bottom`,
      visible solo cuando `estaActiva`), quitar `border-bottom` bajo la misma condición,
      conservando siempre `border-top`.
- [x] 1.4 Revisar el diff final de `construirTarea(tarea)` y confirmar que las tarjetas de tareas
      normales (`ES_DESCANSO` falso) y las tarjetas de descanso no `EN_CURSO` (pendientes o
      finalizadas) no cambian ninguna línea de su render actual.

## 2. Compilación y verificación

- [x] 2.1 Ejecutar `compilar_y_previsualizar` sobre el formulario `170421183-misTareas` y esperar
      respuesta `exitoso: true`.
- [x] 2.2 Releer en frío (sin confiar en el estado previo) el `.js` compilado en
      `form.html`/`form.json` buscando el fragmento de `construirTarea`, para confirmar que el
      cambio quedó persistido tal como se escribió.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/misTareas.spec.js` (crear si no existe, o extender si ya existe),
      agregar un escenario que deje una tarea de descanso en estado `EN_CURSO` y verifique:
      `border-left-color` del `card-body` en `#888888`, ausencia del `<span>` de badge de
      prioridad, y que el contenedor del timer tenga `border-top` pero no `border-bottom`.
- [x] 3.2 Agregar al mismo spec un escenario de regresión con una tarea normal `EN_CURSO` y otro
      con una tarea de descanso pendiente/finalizada, verificando en ambos que el `card-body`
      sigue mostrando el color de prioridad, el badge de prioridad y (cuando aplique mostrar el
      timer) ambos bordes (`border-top` y `border-bottom`).
