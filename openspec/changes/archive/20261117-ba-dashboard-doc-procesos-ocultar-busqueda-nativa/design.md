## Context

Ver `proposal.md` - Why. El formulario `abm/dashboardDocumentacionProcesos`
(`170771186-dashboardDocumentacionProcesos`) tiene dos grillas DataTables (`GRID_PRIORIDAD_DOC_PROC`,
`GRID_CONSULTAR_DOC_PROC`) con carga en momentos distintos: la primera al entrar al formulario, la
segunda recién al cambiar a la pestaña "Consultar documentación"
(`cargarGrillaConsultarDocSiHaceFalta()` en `eventos/170771186-FORM_onLoad.js`). Ambos inputs custom
de búsqueda (`BUSCAR_PRIORIDAD_DASHD`, `BUSCAR_CONSULTAR_DOC_DASHD`) comparten hoy la clase
`.barraBusqueda`, y `moverBusqueda()` (`Plantillas/Portal de Tickets/plantilla.js`, ~línea 521)
rebindea ese selector global contra el `$filtroReal` de cada tabla `.tabla-sin-bordes` que encuentra
en su `.each()`, sin acotarlo por grilla. El patrón ya se resolvió una vez en `abm/misTareas`
(change `ba-fix-modal-archivados-mistareas`, `eventos/170421183-FORM_SCRIPTS.js`).

## Goals / Non-Goals

**Goals:**
- Ocultar la barra nativa de ambas grillas sin flash visual.
- Que el binding de cada input custom sobreviva sin importar el orden/momento de carga de las
  grillas.

**Non-Goals:**
- No se toca `moverBusqueda()` en `Plantillas/Portal de Tickets/plantilla.js` (la usan otros
  formularios).
- No se modifica `abm/misTareas` ni su solución ya aplicada.
- No se cambia el data source ni las columnas de ninguna de las dos grillas (eso es responsabilidad
  de las capabilities `grilla-prioridad-tickets` y `grilla-consultar-documentacion-datos-reales`, ya
  existentes y sin cambios).

## Decisions

- **Ocultar vía jQuery `.hide()` fijo, no vía lógica de binding**: ocultar `.dataTables_filter`
  **scopeado por el ID real de cada grilla** (`#GRID_PRIORIDAD_DOC_PROC .dataTables_filter` /
  `#GRID_CONSULTAR_DOC_PROC .dataTables_filter`), no por el ID autogenerado por DataTables
  (`#DataTables_Table_N_filter`) como se asumió originalmente — ese `N` depende del orden global de
  inicialización de TODOS los DataTables de la página (incluidos los del shell del portal), no es fijo
  `0`/`1` para estas dos grillas en particular (confirmado en vivo: con la instancia real montada, el
  ID autogenerado no correspondía a ninguna de las dos grillas y la regla CSS global ya existente en
  `plantilla.css` para `.DataTables_Table_0_filter` tampoco aplicaba). Alternativa descartada: ocultar
  solo con `z-index`/overlay del input custom — no cumple el criterio de aceptación de "nunca visible
  ni un instante".
- **Esperar a que el input nativo exista antes de ocultar/bindear (`ejecutarCuandoExistaFiltroNativo`)**:
  `FuncionesGrillas.llenarGrilla()` no inicializa el DataTable (ni crea su input nativo de búsqueda) de
  forma sincrónica — confirmado en vivo inyectando JS en la página real: el input tarda
  perceptiblemente en aparecer en el DOM después de que `llenarGrilla()` retorna (ni siquiera
  `setTimeout(fn, 0)` alcanza a esperarlo). Llamar a `ocultarBarraBusquedaNativa()`/`moverBusqueda()`/
  `bindearBusquedaGrilla()` inmediatamente después de `llenarGrilla()` (como en un borrador anterior de
  este change) hace que `moverBusqueda()` no encuentre el input real ("No encontré el input de
  búsqueda real para esta tabla", warning propio de `plantilla.js`) y toda la tanda quede sin efecto
  para esa grilla — esta es la causa raíz real del bug reportado, no solo la clase de binding
  compartida. Se agrega un polling por `requestAnimationFrame` (con tope de seguridad de ~300
  intentos) que espera a que `#idGrilla .dataTables_filter input[type="search"]` exista de verdad
  antes de disparar el callback de ocultar/bindear.
- **Separar la clase de binding (`barraBusquedaColumna` vs `barraBusqueda`)**: mismo enfoque que
  `abm/misTareas` (`ba-fix-modal-archivados-mistareas`). Evita que `moverBusqueda()` itere el mismo
  input dos veces por pertenecer a un selector global compartido. Alternativa descartada: acotar
  `moverBusqueda()` para que reciba un selector por grilla — se descarta porque es una función
  compartida con otros formularios (fuera de alcance, ver proposal.md).
- **Re-bind explícito post-`moverBusqueda()` en `bindearBusquedaGrilla`**: después de que
  `cargarGrillaConsultarDocSiHaceFalta()` dispara el load (y por lo tanto una nueva corrida de
  `moverBusqueda()`), volver a bindear `BUSCAR_PRIORIDAD_DASHD` contra su propio `$filtroReal` para
  blindar el caso en que igual quede algún listener cruzado, en línea con la referencia de
  `misTareas`.

## Risks / Trade-offs

- [Riesgo] Cambiar la clase de `BUSCAR_PRIORIDAD_DASHD` podría romper algún estilo CSS que dependa de
  `.barraBusqueda` → Mitigación: verificar en `compilar_y_previsualizar` que el input conserve su
  estilo visual (agregar la clase nueva además de mantener cualquier clase de estilo no relacionada
  al binding, si la hubiera).
- [Riesgo] Ocultar el contenedor nativo por CSS en vez de JS podría no aplicar si DataTables regenera
  el DOM del filtro en cada load de grilla → Mitigación: aplicar el ocultamiento dentro del mismo
  callback que corre después de cada inicialización de DataTable (no solo una vez al `FORM_onLoad`),
  igual que se re-bindea la búsqueda.
