## 1. Investigación previa

- [x] 1.1 Releer `AGENTS.md` de `abm/misTareas` (`170421183-misTareas`) y confirmar, con
  `obtener_estado_formulario`/lectura fresca de `form.html`, el markup actual del modal
  `#modal-tareas-columna` (header, body, contenedor de `GRID_TAREAS_COLUMNA`) y las clases
  Bootstrap/CSS que hoy generan el scroll del modal completo.
- [x] 1.2 En `eventos/170421183-FORM_SCRIPTS.js`, localizar la función que abre
  `modal-tareas-columna` al click en `icon-eye` y confirmar si ya tiene disponible el color de la
  columna de origen (mismo valor usado para pintar el header/indicador circular de esa columna) o
  si hay que derivarlo del `data-status`/estilo del header.

## 2. Círculo de color en el título

- [x] 2.1 Si el cambio requiere agregar un elemento nuevo al markup del título del modal (p. ej.
  un `<span>` fijo para el círculo), crearlo con `crear_control`/`modificar_control` según
  corresponda — nunca editando `form.html` a mano.
  (No hizo falta: `.modal-title` ya se reescribe por completo en cada apertura vía JS —
  `abrirModalTareasColumna()` pasó de `.text()` a `.html()`, inyectando el `<span>` del círculo +
  el texto en la misma llamada. No hay markup estático que crear.)
- [x] 2.2 En el JS que abre la modal (`eventos/170421183-FORM_SCRIPTS.js`, evento ya existente),
  setear el `background-color` del círculo de título con el color real de la columna de origen
  antes de mostrar la modal, y verificar manualmente que el texto del título se mantiene en
  negrita sin cambios.
- [x] 2.3 Tras cualquier cambio estructural de control, correr `compilar_y_previsualizar` y
  verificar en frío (`form.json`/`form.html`, buscando el ID puntual del control) que el nuevo
  elemento quedó persistido.
  (Sin cambio estructural de control en este grupo — igual se corrió `compilar_y_previsualizar`
  tras editar el `.js`, por la regla activa de la skill `jkmate-apply`, y se confirmó releyendo
  `eventos/170421183-FORM_SCRIPTS.js` en frío.)

## 3. Scroll acotado a la grilla

- [x] 3.1 Ajustar el CSS/clases del contenido del modal (fuera de la grilla) para eliminar su
  scroll vertical propio, vía la propiedad `RESPONSIVE`/clases existentes del control — nunca con
  estilos en línea de ancho/alto fijo.
  (No fue necesario: una vez acotada la altura de `.dataTables_scrollBody` — 3.2 — el resto del
  modal nunca llegó a exceder el alto disponible, confirmado en la verificación manual de 5.1.)
- [x] 3.2 Confirmar (inspección de DataTables ya inicializado sobre `GRID_TAREAS_COLUMNA`) que
  `.dataTables_scrollBody` ya tiene o puede recibir una altura máxima fija para habilitar su
  propio scroll vertical independiente del resto del modal.
  (El contenedor `.dataTables_scrollBody` ya existe en runtime — DataTables lo inicializa
  globalmente para esta grilla aunque no se vea su configuración en este checkout. Se agregó la
  regla `#GRID_TAREAS_COLUMNA .dataTables_scrollBody { max-height: 50vh; overflow: hidden auto
  !important; overflow-x: hidden; overflow-y: auto; }` en el control HTMLBOX
  `CSS_AJUSTES_MISTAREAS` (`170772588`, propiedad `TEXTO`) vía `modificar_control`.)
- [x] 3.3 Tras cualquier cambio estructural, correr `compilar_y_previsualizar` y releer
  `form.html` en frío para confirmar que las clases/estilos quedaron aplicados al contenedor
  correcto.
  (Compilado y verificado en frío — la regla quedó en `form.html` sobre `.dataTables_scrollBody`
  de `GRID_TAREAS_COLUMNA`, con `!important` agregado a `overflow` a pedido del desarrollador.)

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/mistareas.spec.js` (crear si no existe un spec de este formulario),
  agregar un caso que abra `modal-tareas-columna` desde una columna con pocas tareas y verifique
  que el título incluye el círculo de color con el `background-color` esperado para esa columna.
  (Agregado en `playwright/specs/misTareas.spec.js` -- el spec del formulario ya existía con ese
  nombre, no `mistareas.spec.js`.)
- [x] 4.2 Agregar un caso que abra `modal-tareas-columna` desde una columna con suficientes tareas
  para exceder el alto disponible, y verifique que el modal completo no tiene scrollbar vertical
  propio (p. ej. `scrollHeight` == `clientHeight` del contenedor del modal fuera de la grilla)
  mientras `.dataTables_scrollBody` sí lo tiene.
- [x] 4.3 Agregar un caso que abra la modal desde dos columnas distintas y verifique que el color
  del círculo del título cambia según la columna de origen.

## 5. Verificación manual

- [x] 5.1 Validar visualmente, con captura, el modal abierto desde una columna con pocas filas
  (sin scroll) y desde una columna con muchas filas (con scroll activo solo en la grilla),
  confirmando que el layout no se rompe en ningún caso — requiere confirmación explícita del
  desarrollador.
  (Confirmado explícitamente por el desarrollador tras probar manualmente ambos casos: "probé
  manualmente y te confirmo que quedó todo bien".)
