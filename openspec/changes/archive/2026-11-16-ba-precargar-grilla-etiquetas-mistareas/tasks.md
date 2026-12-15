## 1. Investigación del JS actual

- [x] 1.1 Localizar en `abm/misTareas/eventos/` el evento click de `btnbuscar` (carga actual de la
  grilla de `#modal-select-etiqueta`) y el/los evento(s) de apertura de `#modal-agregar-tarea`
  (alta y edición), y verificar cuál función realiza hoy la llamada que trae el catálogo de
  etiquetas (`WebserviceJKMT.Ejecutar()` sobre `PROC_LIST_ETIQUETAS_TAREAS`)

## 2. Implementación

- [x] 2.1 Extraer la carga de la grilla de etiquetas a una función propia (ya que el código de
  evento ya existe, se edita directo el `.js` en `eventos/` sin pasar por tool MCP) y verificar que
  queda invocable tanto desde el evento de apertura del modal como, si hiciera falta, desde otro
  punto
- [x] 2.2 Llamar a esa función desde el evento de apertura de `#modal-agregar-tarea` (cubriendo
  alta y edición de tarea) y verificar, leyendo el código, que se dispara antes de que el usuario
  pueda tocar `btnbuscar`
- [x] 2.3 Quitar la llamada de carga de la grilla del evento click de `btnbuscar`, dejando que ese
  evento solo abra `#modal-select-etiqueta`, y verificar que no queda ninguna otra invocación
  residual a la carga en ese handler
- [x] 2.4 Ejecutar `compilar_y_previsualizar` sobre `abm/misTareas` y confirmar `exitoso: true`

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/mistareas.spec.js` (crear si no existe, o extender si ya existe),
  agregar un caso que abra `#modal-agregar-tarea` (alta), espere a que la red/estado confirme que
  la grilla de `#modal-select-etiqueta` ya tiene filas cargadas, y luego toque `btnbuscar` sin que
  se dispare una nueva request de carga del catálogo de etiquetas
- [x] 3.2 Agregar el mismo caso para edición de una tarea existente con etiquetas ya asociadas,
  verificando además que las etiquetas previamente asociadas siguen apareciendo preseleccionadas en
  la grilla precargada

## 4. Verificación manual

- [x] 4.1 Abrir manualmente `#modal-agregar-tarea` (alta y edición) en la instancia local y
  confirmar visualmente que al tocar la lupa ya no se ve el parpadeo (carga anterior seguida de
  carga nueva) — reportar al desarrollador con captura o descripción explícita de lo observado

## 5. Implementación — picker de etiquetas del panel de filtros

- [x] 5.1 Localizar en `abm/misTareas/eventos/` el evento click de `BTN_FILTROS`
  (`170421183-17042366-BTN_FILTROS_CLICK.js`, que llama a `toggleFiltrosPopover`/
  `abrirFiltrosPopover` en `FORM_SCRIPTS.js`) y la lupa de `INPUT_ETIQUETAS_FILTRO`
  (`btnBuscarEtiquetasFiltro`, que hoy dispara `cargarGrillaSelEtiquetasFiltro()`)
- [x] 5.2 Llamar a `cargarGrillaSelEtiquetasFiltro()` desde `abrirFiltrosPopover()` (apertura del
  panel de filtros), antes de que el usuario pueda tocar la lupa de `INPUT_ETIQUETAS_FILTRO`
- [x] 5.3 Quitar la llamada a `cargarGrillaSelEtiquetasFiltro()` de `btnBuscarEtiquetasFiltro`,
  dejando que ese handler solo abra `#modal-select-etiquetas-filtro`
- [x] 5.4 Ejecutar `compilar_y_previsualizar` sobre `abm/misTareas` y confirmar `exitoso: true`

## 6. Testing automatizado (Playwright) — picker de filtros

- [x] 6.1 En `playwright/specs/misTareas.spec.js`, agregar un caso que abra el panel de filtros
  (`BTN_FILTROS`), espere a que la red/estado confirme que la grilla de
  `#modal-select-etiquetas-filtro` ya tiene filas cargadas, y luego toque la lupa de
  `INPUT_ETIQUETAS_FILTRO` sin que se dispare una nueva request de carga del catálogo de etiquetas
- [x] 6.2 Verificar, en el mismo caso o uno adicional, que al reabrir el panel de filtros con
  etiquetas ya aplicadas desde una búsqueda anterior, esas etiquetas siguen apareciendo
  preseleccionadas en la grilla precargada

## 7. Verificación manual — picker de filtros

- [x] 7.1 Abrir manualmente el panel de filtros (`BTN_FILTROS`) en la instancia local y confirmar
  visualmente que al tocar la lupa de `INPUT_ETIQUETAS_FILTRO` ya no se ve el parpadeo (carga
  anterior seguida de carga nueva) — reportar al desarrollador con captura o descripción explícita
  de lo observado
