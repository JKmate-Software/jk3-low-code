## 1. Estado filtrable en el markup

- [x] 1.1 En `armarHtmlManual` (`eventos/1125813953-FORM_SCRIPTS.js:273`), agregar a la tarjeta
      `.mm-manual-card` un atributo `data-estado="completado"`/`data-estado="pendiente"` según
      `manual.porcentaje === 100`.
- [x] 1.2 En `armarHtmlFiltros` (`eventos/1125813953-FORM_SCRIPTS.js:261`), agregar a cada
      `<span class="mm-filtro">` un atributo `data-filtro="todos"`/`"pendientes"`/`"completados"`
      para poder identificarlos al bindear el click, sin depender del texto visible.

## 2. Lógica de filtrado y resaltado

- [x] 2.1 En `cargarMisManuales` (`eventos/1125813953-FORM_SCRIPTS.js:72`), agregar un binding
      delegado `$("#htmlMisManuales").off("click.mmFiltrar").on("click.mmFiltrar", ".mm-filtro", ...)`
      siguiendo el mismo patrón namespaced ya usado por `click.mmColapsar`/`click.mmAbrirAyuda`.
- [x] 2.2 En el handler, leer `data-filtro` del elemento clickeado y mostrar/ocultar cada
      `.mm-manual-card` según su `data-estado` (todas visibles si el filtro es "todos").
- [x] 2.3 En el mismo handler, quitar `mm-filtro-activo` de todos los `.mm-filtro` y agregársela
      solo al clickeado.
- [x] 2.4 No modificar los contadores de `armarHtmlFiltros` (`[PENDIENTES]`/`[COMPLETADOS]`) al
      filtrar — siguen reflejando el `tally` calculado en la carga, no la cantidad visible.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/mis_manuales.spec.js`, agregar un caso que haga click en el filtro
      "Pendientes" y verifique que solo queden visibles tarjetas `.mm-manual-card` con
      `data-estado="pendiente"`.
- [x] 3.2 Agregar un caso que haga click en "Completados" y verifique que solo queden visibles
      tarjetas con `data-estado="completado"`.
- [x] 3.3 Agregar un caso que, tras aplicar "Pendientes" o "Completados", haga click en "Todos" y
      verifique que vuelven a estar visibles todas las tarjetas `.mm-manual-card`.
- [x] 3.4 Agregar un caso que verifique que al hacer click en un filtro, ese filtro (y solo ese)
      queda con la clase `mm-filtro-activo`.

## 4. Compilación y verificación

- [x] 4.1 Como el cambio es únicamente código de un evento ya existente (`FORM_SCRIPTS.js`), editar
      el `.js` directo no requiere ninguna tool MCP de estructura; igual correr
      `compilar_y_previsualizar` para que el formulario sirva el JS actualizado, y releer en frío
      `eventos/1125813953-FORM_SCRIPTS.js` para confirmar que el cambio persistió.
- [x] 4.2 Correr los specs de `playwright/specs/mis_manuales.spec.js` (existentes + los nuevos de
      la sección 3) contra la instancia local y confirmar que pasan.
