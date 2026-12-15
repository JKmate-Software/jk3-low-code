## 1. Investigación previa

- [x] 1.1 Revisar `AGENTS.md` del formulario `notificaciones` (ID `170771189`) y su catálogo de
      eventos (`listar_catalogo_eventos`) para confirmar el evento real donde se carga/pinta
      `GRID_NOTIFICACIONES` (candidato: evento de carga de datos de la grilla, no
      `GRID_NOTIFICACIONES_ONPINTARCELDA` — ver `design.md`, Decisions), y verificar completado
      cuando se identifica el nombre exacto del evento y archivo `.js` a editar en `eventos/`.
      Confirmado: la grilla se carga desde `notifCargarGrilla()` (evento `FORM_SCRIPTS`, archivo
      `eventos/170771189-FORM_SCRIPTS.js`), en el callback de éxito de
      `WebserviceJKMT.Ejecutar("PROC_LIST_NOTIF_MSJ_TICKET", ...)`, justo después de
      `FuncionesGrillas.llenarGrilla("GRID_NOTIFICACIONES", filas)` — evento ya existente, se edita
      directo sin tool MCP.

## 2. Implementación

- [x] 2.1 Editar el `.js` del evento identificado en 1.1 (archivo ya existente en `eventos/`, según
      regla del repo: un evento ya existente se edita directo, sin tool MCP) agregando la función
      que replica `mostrarMensajeVacio()` (ver `design.md` y
      `specs/notificaciones/estado-vacio-grilla-notificaciones/spec.md`): inserta el bloque
      `.mensaje-sin-resultados` acotado al contenedor de `GRID_NOTIFICACIONES` cuando la cantidad de
      resultados es 0, removiendo cualquier bloque previo antes de reevaluar.
      Implementado como `notifMostrarMensajeVacio(cantResultados)` en `FORM_SCRIPTS.js`, invocada
      desde `notifCargarGrilla()` con `filas.length` justo después de `llenarGrilla`.
- [x] 2.2 Implementar el manejo de timing: pintar directo si `.dataTables_scroll` de
      `GRID_NOTIFICACIONES` ya está en el DOM, o esperar `draw.dt` acotado (`$grid.one("draw.dt",
      ...)`) en caso contrario — verificar leyendo el código agregado y confirmando que no usa
      ningún selector global (`$(".dataTables_scroll")` sin acotar a `$grid`).
      Verificado: todos los selectores parten de `$grid = $("#GRID_NOTIFICACIONES")`, sin ningún
      `$(".dataTables_scroll")`/`$(".mensaje-sin-resultados")` sin acotar.
- [x] 2.3 Si el paso 1.1 determina que la lógica requiere un evento que hoy no existe para
      `GRID_NOTIFICACIONES` (en vez de uno ya existente a editar), crearlo con la tool MCP
      `crear_evento_control`/`crear_evento_columna_grilla` según corresponda (el JS se persiste en
      la misma llamada) — no aplica si 1.1 confirma que ya existe un evento editable.
      No aplica: 1.1 confirmó que `FORM_SCRIPTS` ya existe y es editable directo.
- [x] 2.4 Si el paso 2.3 aplicó (evento nuevo) o se agregó/modificó cualquier elemento de
      estructura del formulario, correr `compilar_y_previsualizar`, esperar `exitoso: true`, y
      recién entonces releer en frío la porción relevante de `form.json`/`form.html` (buscar el ID
      puntual, no listar el árbol completo) para confirmar que compiló correctamente. Si el paso 2.1
      fue edición directa de un evento ya existente (sin 2.3), igual correr
      `compilar_y_previsualizar` tras el cambio (regla del repo: editar el `.js` de un evento ya
      existente también requiere recompilar).
      `compilar_y_previsualizar(170771189)` → `exitoso: true`, `compiladoExitosamente: true`.
      Releído en frío `eventos/170771189-FORM_SCRIPTS.js`: `notifMostrarMensajeVacio` y su
      invocación desde `notifCargarGrilla()` persistidas correctamente.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear o actualizar `playwright/specs/notificaciones.spec.js` con un caso que, logueado
      contra una cuenta sin notificaciones (o simulando/filtrando a un estado sin registros), abra
      `notificaciones` y verifique que `GRID_NOTIFICACIONES` muestra el bloque
      `.mensaje-sin-resultados` con el texto "No se encontraron notificaciones."
      Agregado `abm/notificaciones -- estado vacío de la grilla` > `sin notificaciones muestra el
      mensaje de estado vacío` (mock de `PROC_LIST_NOTIF_MSJ_TICKET` con dataset vacío).
      Corrido (`npm test -- specs/notificaciones.spec.js -g "estado vacío de la grilla"`): 2
      passed.
- [x] 3.2 Agregar un caso en el mismo spec que, logueado contra una cuenta con notificaciones
      existentes, verifique que `GRID_NOTIFICACIONES` muestra las filas normalmente y que NO
      aparece ningún `.mensaje-sin-resultados` dentro de su contenedor.
      Agregado en el mismo describe: `con notificaciones no aparece ningún mensaje de estado vacío`.
- [x] 3.3 Si el formulario bajo prueba tiene más de una grilla en la misma página, agregar un caso
      que verifique que el mensaje de `GRID_NOTIFICACIONES` no aparece duplicado ni afecta a la
      otra grilla (Requirement: Aislamiento frente a otras grillas en la misma página).
      No aplica: `form.json` de `notificaciones` (170771189) tiene una sola grilla
      (`GRID_NOTIFICACIONES`), ninguna otra en la misma página.

## 4. Verificación manual

- [x] 4.1 Con el desarrollador, confirmar visualmente (preferentemente con captura) que el ícono +
      texto del estado vacío de `GRID_NOTIFICACIONES` tiene el mismo estilo (tamaño, color atenuado,
      centrado) que `GRID_MISTICKETS`/`GRID_MISFACTURAS` en `portal_de_tickets`.
      Confirmado por el desarrollador: "confirmo ya quedo perfecto".
