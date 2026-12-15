## 1. Ocultar barra nativa de DataTables

- [x] 1.1 En `eventos/170771186-FORM_onLoad.js`, agregar una función propia (camelCase, declarada
      junto al resto de funciones del evento) que oculte vía jQuery `.hide()` el contenedor
      `.dataTables_filter` de cada grilla, scopeado por su ID real (`#GRID_PRIORIDAD_DOC_PROC
      .dataTables_filter` / `#GRID_CONSULTAR_DOC_PROC .dataTables_filter`) — no por el ID
      autogenerado `#DataTables_Table_N_filter` que se asumió al redactar la task originalmente (ver
      design.md, Decisions: ese `N` no es fijo `0`/`1` para estas dos grillas en esta instancia). Se
      agregó además `ejecutarCuandoExistaFiltroNativo()`, que espera (polling por
      `requestAnimationFrame`) a que el input nativo exista de verdad antes de ocultar/bindear —
      `FuncionesGrillas.llenarGrilla()` no inicializa el DataTable de forma sincrónica, confirmado en
      vivo con Claude in Chrome contra la instancia real (causa raíz del bug, no solo la clase de
      binding compartida). Verificar invocando la función en el callback de inicialización de cada
      grilla (la de `GRID_PRIORIDAD_DOC_PROC` en el load inicial, la de `GRID_CONSULTAR_DOC_PROC`
      dentro de `cargarGrillaConsultarDocSiHaceFalta()`).
- [x] 1.2 Compilar con `compilar_y_previsualizar` y releer en frío `eventos/170771186-FORM_onLoad.js`
      (buscar la función agregada) para confirmar que el cambio quedó persistido.

## 2. Aislar el binding de búsqueda custom entre grillas

- [x] 2.1 Separar la clase CSS de `BUSCAR_CONSULTAR_DOC_DASHD` de `.barraBusqueda` (usar una clase
      propia, ej. `.barraBusquedaConsultarDoc`, mismo patrón que `abm/misTareas` con
      `.barraBusquedaColumna`) con `modificar_control`, dejando `BUSCAR_PRIORIDAD_DASHD` con
      `.barraBusqueda`. Verificar con `obtener_estado_formulario` (buscando el ID puntual del
      control) que la clase quedó aplicada tras `compilar_y_previsualizar`.
- [x] 2.2 En `bindearBusquedaGrilla(idInput, idGrilla)` (`eventos/170771186-FORM_onLoad.js`), ajustar
      el selector que usa cada llamada para que matchee la clase correspondiente de cada input
      (`.barraBusqueda` para `BUSCAR_PRIORIDAD_DASHD`, `.barraBusquedaConsultarDoc` para
      `BUSCAR_CONSULTAR_DOC_DASHD`), y re-bindear explícitamente cada input contra su propio
      `$filtroReal` después de cada corrida de `moverBusqueda()`. Verificar leyendo el `.js`
      compilado tras `compilar_y_previsualizar`.
- [x] 2.3 Compilar con `compilar_y_previsualizar` y releer en frío `form.json`/`form.html` buscando
      el control `BUSCAR_CONSULTAR_DOC_DASHD` para confirmar la clase nueva.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/dashboardDocumentacionProcesos.spec.js` (ya existía), agregar un caso
      que verifique que el `.dataTables_filter` de ambas grillas no es visible tras cargar el
      formulario y tras cambiar a la pestaña "Consultar documentación" (no por los IDs autogenerados
      `#DataTables_Table_0_filter`/`_1_filter` asumidos originalmente — ver design.md). Corrido con
      `npm test -- specs/dashboardDocumentacionProcesos.spec.js -g "..."`: PASA.
- [x] 3.2 En el mismo archivo, agregar un caso que: escriba en `BUSCAR_CONSULTAR_DOC_DASHD` y
      verifique que solo se filtran filas de `GRID_CONSULTAR_DOC_PROC`; luego vuelva a la pestaña
      "Prioridad por tickets", escriba en `BUSCAR_PRIORIDAD_DASHD` y verifique que solo se filtran
      filas de `GRID_PRIORIDAD_DOC_PROC` (reproduciendo el orden de navegación que gatilla el bug).
      Corrido con `npm test -- specs/dashboardDocumentacionProcesos.spec.js -g "..."`: PASA.

## 4. Verificación manual

- [x] 4.1 Confirmación del desarrollador (con captura, 2026-11-17, soporte@jkmatesoftware.com.ar) de
      que ninguna barra nativa se ve ni brevemente al cargar cada pestaña, y de que ambas búsquedas
      custom siguen funcionando correctamente después de navegar entre pestañas en el orden descrito
      en 3.2.
